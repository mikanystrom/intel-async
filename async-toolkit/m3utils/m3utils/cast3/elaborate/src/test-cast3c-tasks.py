#!/usr/bin/env python3
"""Test cast3c task inlining (Phase D1+D2).

Validates the task inlining logic using a Python S-expression
implementation that mirrors the Scheme code in cast3c-tasks.scm.
This approach avoids mscheme dependency while verifying the
transformation semantics.

April 15, 2026 -- Agent D
"""

import sys
import copy

TESTS_PASSED = 0
TESTS_FAILED = 0


# ===================================================================
# S-expression utilities (Python representation)
# ===================================================================
# S-expressions are represented as nested Python lists.
# Atoms are strings (for symbols/identifiers) or ints.
# Example: (seq (recv (ident "L") (ident "x")))
#       -> ["seq", ["recv", ["ident", "L"], ["ident", "x"]]]

def is_list(x):
    return isinstance(x, list)


# ===================================================================
# Python mirror of cast3c-tasks.scm
# ===================================================================

def extract_tasks(sexp):
    """Walk sexp tree and collect all chp-task-def nodes."""
    if not is_list(sexp):
        return []
    if len(sexp) > 0 and sexp[0] == "chp-task-def":
        return [sexp]
    result = []
    for child in sexp[1:]:
        result.extend(extract_tasks(child))
    return result


def build_task_table(tasks):
    """Build dict mapping task name -> (formals, body)."""
    table = {}
    for tdef in tasks:
        name = tdef[1]
        formals_node = tdef[2]
        # tdef[3] is return type (void)
        body = tdef[4]
        formals = formals_node[1:] if is_list(formals_node) and formals_node[0] == "formals" else []
        table[name] = (formals, body)
    return table


def build_subst_map(formals, actuals):
    """Map formal names to actual expressions."""
    m = {}
    for f, a in zip(formals, actuals):
        fname = f[1]  # (formal "name" dir type) -> "name"
        m[fname] = a
    return m


def subst_expr(expr, subst_map):
    """Substitute identifiers in an expression."""
    if not is_list(expr):
        return expr
    if len(expr) == 0:
        return expr
    if expr[0] == "ident" and len(expr) > 1:
        if expr[1] in subst_map:
            return copy.deepcopy(subst_map[expr[1]])
        return expr
    return [expr[0]] + [subst_expr(e, subst_map) for e in expr[1:]]


def subst_stmt(stmt, subst_map):
    """Substitute identifiers in a statement."""
    if not is_list(stmt):
        return stmt
    if len(stmt) == 0:
        return stmt
    tag = stmt[0]

    if tag in ("seq", "par"):
        return [tag] + [subst_stmt(s, subst_map) for s in stmt[1:]]
    if tag == "loop":
        return ["loop", subst_stmt(stmt[1], subst_map)]
    if tag in ("sel", "det-sel"):
        return [tag] + [subst_guard(g, subst_map) for g in stmt[1:]]
    if tag == "send":
        return ["send", subst_expr(stmt[1], subst_map), subst_expr(stmt[2], subst_map)]
    if tag == "recv":
        return ["recv", subst_expr(stmt[1], subst_map), subst_expr(stmt[2], subst_map)]
    if tag == "assign":
        return ["assign", subst_expr(stmt[1], subst_map), subst_expr(stmt[2], subst_map)]
    if tag == "var-decl":
        return stmt  # do not substitute in decl name
    if tag == "var-decl-init":
        return ["var-decl-init", stmt[1], stmt[2], subst_expr(stmt[3], subst_map)]
    if tag in ("chp", "chp-block"):
        return [tag, subst_stmt(stmt[1], subst_map)]
    if tag == "call":
        return ["call", stmt[1]] + [subst_expr(a, subst_map) for a in stmt[2:]]
    if tag in ("skip", "ghost-assign", "ghost-var-decl", "ghost-var-decl-init"):
        return stmt
    if tag == "assert":
        return ["assert", subst_expr(stmt[1], subst_map)]
    # Default: recurse
    return [tag] + [subst_stmt(c, subst_map) if is_list(c) else c for c in stmt[1:]]


def subst_guard(g, subst_map):
    if is_list(g) and g[0] == "guard":
        return ["guard", subst_expr(g[1], subst_map), subst_stmt(g[2], subst_map)]
    if is_list(g) and g[0] == "else-guard":
        return ["else-guard", subst_stmt(g[1], subst_map)]
    return g


def inline_tasks_stmt(stmt, task_table):
    """Inline task calls in a statement."""
    if not is_list(stmt):
        return stmt
    if len(stmt) == 0:
        return stmt
    tag = stmt[0]

    if tag == "call":
        name = stmt[1]
        if name in task_table:
            formals, body = task_table[name]
            actuals = stmt[2:]
            sm = build_subst_map(formals, actuals)
            inlined = subst_stmt(body, sm)
            return inline_tasks_stmt(inlined, task_table)
        return stmt

    if tag in ("seq", "par"):
        return [tag] + [inline_tasks_stmt(s, task_table) for s in stmt[1:]]
    if tag == "loop":
        return ["loop", inline_tasks_stmt(stmt[1], task_table)]
    if tag in ("sel", "det-sel"):
        return [tag] + [inline_tasks_guard(g, task_table) for g in stmt[1:]]
    if tag in ("chp", "chp-block"):
        return [tag, inline_tasks_stmt(stmt[1], task_table)]
    if tag == "chp-task-def":
        return "skip"
    # Leave other statements unchanged
    return stmt


def inline_tasks_guard(g, task_table):
    if is_list(g) and g[0] == "guard":
        return ["guard", g[1], inline_tasks_stmt(g[2], task_table)]
    if is_list(g) and g[0] == "else-guard":
        return ["else-guard", inline_tasks_stmt(g[1], task_table)]
    return g


def rewrite_sexp(sexp, task_table):
    """Rewrite entire S-expression, inlining tasks in CHP bodies."""
    if not is_list(sexp):
        return sexp
    if len(sexp) == 0:
        return sexp
    tag = sexp[0]
    if tag in ("chp", "chp-block"):
        return [tag, inline_tasks_stmt(sexp[1], task_table)]
    if tag == "chp-task-def":
        return "skip"
    return [tag] + [rewrite_sexp(child, task_table) for child in sexp[1:]]


def inline_tasks(sexp):
    """Top-level: extract tasks, build table, inline."""
    tasks = extract_tasks(sexp)
    if not tasks:
        return sexp
    table = build_task_table(tasks)
    return rewrite_sexp(sexp, table)


# ===================================================================
# Test helpers
# ===================================================================

def check(label, condition):
    global TESTS_PASSED, TESTS_FAILED
    if condition:
        TESTS_PASSED += 1
        print(f"  PASS: {label}")
    else:
        TESTS_FAILED += 1
        print(f"  FAIL: {label}")


def sexp_contains(sexp, target):
    """Check if target string appears anywhere in a nested sexp."""
    if sexp == target:
        return True
    if isinstance(sexp, str) and target in sexp:
        return True
    if is_list(sexp):
        return any(sexp_contains(c, target) for c in sexp)
    return False


def sexp_find_tag(sexp, tag):
    """Find all nodes with given tag in sexp."""
    results = []
    if is_list(sexp) and len(sexp) > 0:
        if sexp[0] == tag:
            results.append(sexp)
        for c in sexp[1:]:
            results.extend(sexp_find_tag(c, tag))
    return results


# ===================================================================
# Test S-expressions
# ===================================================================

BUFFER_SEXP = [
    "cast3-file",
    ["module", "Buffer", ["exports", "Buffer"],
     ["reveal", "T", ["process",
       ["chp-task-def", "forward",
        ["formals",
         ["formal", "L", "-", ["nat-sugar-type", ["int-lit", 8]]],
         ["formal", "R", "+", ["nat-sugar-type", ["int-lit", 8]]],
         ["formal", "x", "-", ["nat-sugar-type", ["int-lit", 8]]]],
        ["void-type"],
        ["seq",
         ["recv", ["ident", "L"], ["ident", "x"]],
         ["send", ["ident", "R"], ["ident", "x"]]]],
       ["chp",
        ["loop",
         ["seq",
          ["var-decl", "x", ["nat-sugar-type", ["int-lit", 8]]],
          ["call", "forward",
           ["ident", "L"], ["ident", "R"], ["ident", "x"]]]]]]]]
]


def main():
    global TESTS_PASSED, TESTS_FAILED

    print("=== cast3c task inlining tests (Phase D1+D2) ===")
    print()

    # -- 1. Task extraction --
    print("--- Task extraction ---")
    tasks = extract_tasks(BUFFER_SEXP)
    check("extract finds one task", len(tasks) == 1)
    check("task name is forward", tasks[0][1] == "forward")
    check("task has 3 formals", len(tasks[0][2]) - 1 == 3)  # minus 'formals' tag

    # -- 2. Task table --
    print()
    print("--- Task table ---")
    table = build_task_table(tasks)
    check("table has forward entry", "forward" in table)
    formals, body = table["forward"]
    check("forward has 3 formals", len(formals) == 3)
    check("body is a seq", body[0] == "seq")
    check("body contains recv", sexp_contains(body, "recv"))
    check("body contains send", sexp_contains(body, "send"))

    # -- 3. Substitution --
    print()
    print("--- Substitution ---")
    sm = {"x": ["ident", "actual_x"]}
    r = subst_expr(["ident", "x"], sm)
    check("substitute ident x -> actual_x", r == ["ident", "actual_x"])

    r2 = subst_expr(["ident", "y"], sm)
    check("non-matching ident unchanged", r2 == ["ident", "y"])

    sm2 = {"L": ["ident", "In"], "x": ["ident", "v"]}
    r3 = subst_stmt(["send", ["ident", "L"], ["ident", "x"]], sm2)
    check("substitute in send", r3 == ["send", ["ident", "In"], ["ident", "v"]])

    r4 = subst_stmt(
        ["seq", ["recv", ["ident", "L"], ["ident", "x"]],
               ["send", ["ident", "R"], ["ident", "x"]]],
        {"L": ["ident", "In"], "R": ["ident", "Out"], "x": ["ident", "v"]})
    check("substitute in seq with recv+send",
          r4 == ["seq",
                 ["recv", ["ident", "In"], ["ident", "v"]],
                 ["send", ["ident", "Out"], ["ident", "v"]]])

    # var-decl should NOT have its name substituted
    r5 = subst_stmt(["var-decl", "x", ["nat-sugar-type", ["int-lit", 8]]],
                     {"x": ["ident", "y"]})
    check("var-decl name not substituted", r5[1] == "x")

    # -- 4. Full inlining --
    print()
    print("--- Full inlining ---")
    result = inline_tasks(copy.deepcopy(BUFFER_SEXP))

    # The CHP body should contain recv and send (inlined from task)
    chp_nodes = sexp_find_tag(result, "chp")
    check("result has chp node", len(chp_nodes) > 0)

    chp_body = chp_nodes[0][1]  # (chp body)
    check("inlined body contains recv", sexp_contains(chp_body, "recv"))
    check("inlined body contains send", sexp_contains(chp_body, "send"))

    # No task calls should remain
    calls = sexp_find_tag(result, "call")
    check("no call nodes remaining", len(calls) == 0)

    # No chp-task-def should remain
    task_defs = sexp_find_tag(result, "chp-task-def")
    check("no chp-task-def remaining", len(task_defs) == 0)

    # The inlined body should be:
    # (loop (seq (var-decl "x" ...) (seq (recv (ident "L") (ident "x"))
    #                                    (send (ident "R") (ident "x")))))
    # The recv should reference L (the actual for formal L)
    recv_nodes = sexp_find_tag(chp_body, "recv")
    check("recv references L", len(recv_nodes) > 0 and
          recv_nodes[0][1] == ["ident", "L"])

    send_nodes = sexp_find_tag(chp_body, "send")
    check("send references R", len(send_nodes) > 0 and
          send_nodes[0][1] == ["ident", "R"])

    # -- 5. No tasks: passthrough --
    print()
    print("--- No tasks: passthrough ---")
    no_task_sexp = [
        "cast3-file",
        ["module", "Buf", ["exports", "Buf"],
         ["reveal", "T", ["process",
           ["chp", ["loop",
             ["seq",
              ["recv", ["ident", "L"], ["ident", "x"]],
              ["send", ["ident", "R"], ["ident", "x"]]]]]]]]
    ]
    result2 = inline_tasks(copy.deepcopy(no_task_sexp))
    check("no-task sexp unchanged", result2 == no_task_sexp)

    # -- 6. Multiple tasks --
    print()
    print("--- Multiple tasks ---")
    multi_sexp = [
        "cast3-file",
        ["module", "Pipe", ["exports", "Pipe"],
         ["reveal", "T", ["process",
           ["chp-task-def", "rd",
            ["formals",
             ["formal", "p", "-", ["nat-sugar-type", ["int-lit", 8]]],
             ["formal", "v", "-", ["nat-sugar-type", ["int-lit", 8]]]],
            ["void-type"],
            ["recv", ["ident", "p"], ["ident", "v"]]],
           ["chp-task-def", "wr",
            ["formals",
             ["formal", "p", "+", ["nat-sugar-type", ["int-lit", 8]]],
             ["formal", "v", "-", ["nat-sugar-type", ["int-lit", 8]]]],
            ["void-type"],
            ["send", ["ident", "p"], ["ident", "v"]]],
           ["chp",
            ["loop",
             ["seq",
              ["var-decl", "x", ["nat-sugar-type", ["int-lit", 8]]],
              ["call", "rd", ["ident", "L"], ["ident", "x"]],
              ["call", "wr", ["ident", "R"], ["ident", "x"]]]]]]]]
    ]
    tasks3 = extract_tasks(multi_sexp)
    check("found 2 tasks", len(tasks3) == 2)

    result3 = inline_tasks(copy.deepcopy(multi_sexp))
    calls3 = sexp_find_tag(result3, "call")
    check("all task calls inlined", len(calls3) == 0)

    chp3 = sexp_find_tag(result3, "chp")
    check("result has recv from rd", sexp_contains(chp3[0], "recv"))
    check("result has send from wr", sexp_contains(chp3[0], "send"))

    # -- 7. Procedure calls preserved --
    print()
    print("--- Procedure calls preserved ---")
    proc_sexp = [
        "cast3-file",
        ["module", "P", ["exports", "P"],
         ["reveal", "T", ["process",
           ["chp-proc-def", "double",
            ["formals",
             ["formal", "x", "-", ["nat-sugar-type", ["int-lit", 8]]]],
            ["nat-sugar-type", ["int-lit", 8]],
            ["assign", ["ident", "double"],
             ["mul", ["ident", "x"], ["int-lit", 2]]]],
           ["chp",
            ["loop",
             ["seq",
              ["recv", ["ident", "L"], ["ident", "x"]],
              ["send", ["ident", "R"],
               ["call", "double", ["ident", "x"]]]]]]]]]
    ]
    result4 = inline_tasks(copy.deepcopy(proc_sexp))
    calls4 = sexp_find_tag(result4, "call")
    check("procedure call preserved", len(calls4) == 1)
    check("call is to double", calls4[0][1] == "double")

    # -- 8. Task calling another task --
    print()
    print("--- Nested task calls ---")
    nested_sexp = [
        "cast3-file",
        ["module", "N", ["exports", "N"],
         ["reveal", "T", ["process",
           ["chp-task-def", "inner",
            ["formals",
             ["formal", "ch", "-", ["nat-sugar-type", ["int-lit", 8]]],
             ["formal", "v", "-", ["nat-sugar-type", ["int-lit", 8]]]],
            ["void-type"],
            ["recv", ["ident", "ch"], ["ident", "v"]]],
           ["chp-task-def", "outer",
            ["formals",
             ["formal", "p", "-", ["nat-sugar-type", ["int-lit", 8]]],
             ["formal", "x", "-", ["nat-sugar-type", ["int-lit", 8]]]],
            ["void-type"],
            ["call", "inner", ["ident", "p"], ["ident", "x"]]],
           ["chp",
            ["loop",
             ["seq",
              ["var-decl", "x", ["nat-sugar-type", ["int-lit", 8]]],
              ["call", "outer", ["ident", "L"], ["ident", "x"]]]]]]]]
    ]
    result5 = inline_tasks(copy.deepcopy(nested_sexp))
    calls5 = sexp_find_tag(result5, "call")
    check("nested task calls fully inlined", len(calls5) == 0)
    chp5 = sexp_find_tag(result5, "chp")
    check("nested inlining produces recv", sexp_contains(chp5[0], "recv"))
    recv5 = sexp_find_tag(chp5[0], "recv")
    check("recv references L (through two levels)", recv5[0][1] == ["ident", "L"])

    # -- Summary --
    print()
    print(f"=== Results: {TESTS_PASSED} passed, {TESTS_FAILED} failed ===")
    return 0 if TESTS_FAILED == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
