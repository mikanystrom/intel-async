/-
  Cast3.Syntax — AST definition for CAST-3 / CHP-3

  Every S-expression node kind in sexp-schema.md has a corresponding
  Lean constructor here.  Mutually recursive types are grouped into
  small `mutual` blocks to keep the kernel happy.
-/
import Cast3.Basic

namespace Cast3

/-! ## Source locations -/

structure SrcLoc where
  file : String
  line : Nat
  col  : Nat
  deriving Repr, BEq, Inhabited

/-! ## Core types: Expr ↔ TypeExpr (mutually recursive) -/

mutual

/-- CHP and elaboration-time expressions -/
inductive Expr : Type where
  -- Atoms
  | ident       (name : VarId)
  | qualified   (intf : IntfId) (name : String)
  | intLit      (val : Int)
  | hexLit      (val : Int)
  | boolLit     (val : Bool)
  | stringLit   (val : String)
  -- Binary operators
  | add         (lhs rhs : Expr)
  | sub         (lhs rhs : Expr)
  | mul         (lhs rhs : Expr)
  | div         (lhs rhs : Expr)
  | mod         (lhs rhs : Expr)
  | exp         (base pow : Expr)
  | eq          (lhs rhs : Expr)
  | ne          (lhs rhs : Expr)
  | lt          (lhs rhs : Expr)
  | gt          (lhs rhs : Expr)
  | le          (lhs rhs : Expr)
  | ge          (lhs rhs : Expr)
  | and         (lhs rhs : Expr)
  | or          (lhs rhs : Expr)
  | xor         (lhs rhs : Expr)
  | lshift      (lhs rhs : Expr)
  | rshift      (lhs rhs : Expr)
  -- Unary operators
  | neg         (e : Expr)
  | not         (e : Expr)
  | pos         (e : Expr)
  -- Access
  | fieldAccess (obj : Expr) (field : String)
  | arrayAccess (arr : Expr) (idx : Expr)
  | bitRange    (e : Expr) (hi lo : Expr)
  -- Probe
  | probe       (chan : Expr)
  -- Function call
  | pack          (inner : Expr)        -- record → bits
  | unpack        (inner : Expr)        -- bits → record
  | call          (func : String) (args : List Expr)
  | callQualified (intf : IntfId) (func : String) (args : List Expr)
  -- Type operations
  | bitsize     (ty : TypeExpr)
  | bytesize    (ty : TypeExpr)
  | first       (ty : TypeExpr)
  | last        (ty : TypeExpr)
  | succ        (e : Expr)
  | pred        (e : Expr)
  | ord         (e : Expr)
  | val         (e : Expr) (ty : TypeExpr)
  | rep         (e : Expr) (ty : TypeExpr)
  | abstract    (e : Expr)
  | decode      (e : Expr) (ty : TypeExpr)
  -- Anonymous array
  | anonArray   (elems : List Expr)
  -- Reduction loops: range inlined as (lo hi) to avoid extra type
  | reduceAdd   (var : VarId) (lo hi : Expr) (body : Expr)
  | reduceMul   (var : VarId) (lo hi : Expr) (body : Expr)
  | reduceAnd   (var : VarId) (lo hi : Expr) (body : Expr)
  | reduceOr    (var : VarId) (lo hi : Expr) (body : Expr)
  | reduceXor   (var : VarId) (lo hi : Expr) (body : Expr)

/-- Type expressions -/
inductive TypeExpr : Type where
  | natType        (lo hi : Expr)
  | natSugar       (width : Expr)
  | intType        (lo hi : Expr)
  | intSugar       (width : Expr)
  | bitsType       (width : Expr)
  | sbitsType      (width : Expr)
  | boolType
  | intUnbounded
  | natUnbounded
  | namedType      (name : TypeId)
  | qualifiedType  (intf : IntfId) (name : TypeId)
  | processType    (ports : List PortDecl)
  | recordType     (fields : List FieldDecl)
  | enumType       (vals : List String)
  | optionType     (inner : TypeExpr)    -- ghost: option T
  | mapType        (key val : TypeExpr)  -- ghost: map from K to V
  | seqType        (elem : TypeExpr)    -- ghost: seq of T
  | setType        (base : TypeExpr)
  | arrayType      (lo hi : Expr) (elem : TypeExpr)
  | channelType    (data : TypeExpr)
  | representsType (abs : TypeExpr) (enc : EncodingStrategy)
  | brandedType    (inner : TypeExpr)
  -- M3-style process type with methods
  | openArrayType  (elem : TypeExpr)
  | processTypeMethods (ports : List PortDecl) (methods : List MethodDecl)

/-- Port declaration: `(port "Name" dir type)` -/
inductive PortDecl : Type where
  | port (name : ChanId) (dir : Direction) (ty : TypeExpr)
  | strapPort (name : String) (ty : TypeExpr)

/-- Record field: `(field "Name" type)` -/
inductive FieldDecl : Type where
  | field (name : String) (ty : TypeExpr)

/-- Process method declaration in process types -/
inductive MethodDecl : Type where
  | procMethod     (name : String) (ret : TypeExpr)
  | taskMethod     (name : String) (ret : TypeExpr)
  | methodOverride (name : String) (newTy : TypeExpr)

end -- mutual: Expr, TypeExpr, PortDecl, FieldDecl, MethodDecl

/-! ## Function formals (depends on TypeExpr only) -/

inductive FormalParam : Type where
  | formal (name : VarId) (dir : Direction) (ty : TypeExpr)

/-! ## Statements: Guard ↔ Stmt (mutually recursive) -/

mutual

/-- Guard in a selection statement -/
inductive Guard : Type where
  | guard (cond : Expr) (body : List Stmt)

/-- CHP statements -/
inductive Stmt : Type where
  | varDecl          (name : VarId) (ty : TypeExpr)
  | varDeclInit      (name : VarId) (ty : TypeExpr) (init : Expr)
  | ghostVarDecl     (name : VarId) (ty : TypeExpr)
  | ghostVarDeclInit (name : VarId) (ty : TypeExpr) (init : Expr)
  | assign           (lhs : Expr) (rhs : Expr)
  | ghostAssign      (lhs : Expr) (rhs : Expr)
  | send             (chan : Expr) (val : Expr)
  | recv             (chan : Expr) (lhs : Expr)
  | skip
  | assert           (cond : Expr)
  | print            (val : Expr)
  | seq              (stmts : List Stmt)
  | par              (stmts : List Stmt)
  | sel              (guards : List Guard)
  | loop             (body : List Stmt)
  | elabLoop         (var : VarId) (lo hi : Expr) (body : List Stmt)
  | elabParLoop      (var : VarId) (lo hi : Expr) (body : List Stmt)
  -- M3-style extensions (2026-04 language redesign)
  | detSel           (guards : List Guard)     -- deterministic selection `[]`
  | simpleIf         (guards : List Guard)     -- `#[ G -> S ]`
  | abort            (msg : Option Expr)
  | block            (decls : List Stmt) (body : List Stmt)  -- `begin ... end`
  | chpBlock         (body : List Stmt)        -- CHP block wrapper
  | chpProcDef       (name : VarId) (formals : List FormalParam)
                     (ret : TypeExpr) (body : Stmt)
  | chpTaskDef       (name : VarId) (formals : List FormalParam)
                     (ret : TypeExpr) (body : Stmt)
  | methodCall       (obj : Expr) (method : String) (args : List Expr)
  | callStmt         (func : String) (args : List Expr)

end -- mutual: Guard, Stmt

/-! ## Subcell statements (depends on Expr, TypeExpr) -/

inductive SubcellStmt : Type where
  | chanDecl  (name : ChanId) (ty : TypeExpr)
  | instance  (name : VarId) (procTy : TypeExpr)
              (actuals : List Expr) (bindings : List Expr)
  | elabLoop  (var : VarId) (lo hi : Expr) (body : List SubcellStmt)
  | elabIf    (guard : Expr) (body : List SubcellStmt)
  | alias     (lhs : String) (rhs : String)
  | replace   (inst : String) (newTy : TypeExpr)

/-! ## Process blocks: NamedEnv ↔ ProcessBlock (mutually recursive) -/

mutual

/-- Named environment: `(named-env "Name" block ...)` -/
inductive NamedEnv : Type where
  | namedEnv (name : String) (blocks : List ProcessBlock)

/-- Process body blocks -/
inductive ProcessBlock : Type where
  | chp              (stmts : List Stmt)
  | subcells         (stmts : List SubcellStmt)
  | prs              (text : String)
  | env              (envs : List NamedEnv)
  -- M3-style process method reveals
  | revealProcMethod (name : String) (body : Stmt)
  | revealTaskMethod (name : String) (body : Stmt)

end -- mutual: NamedEnv, ProcessBlock

/-! ## Generic parameters -/

inductive GenericParam : Type where
  | paramInterface (name : IntfId)
  | paramNat       (name : VarId)
  | paramInt       (name : VarId)
  | paramBool      (name : VarId)
  | paramFunction  (name : VarId)
                   (formals : List FormalParam) (ret : TypeExpr)

/-! ## Import declarations -/

inductive ImportDecl : Type where
  | import_       (intf : IntfId)
  | importAs      (intf : IntfId) (localName : String)
  | fromImport    (intf : IntfId) (name : String)
  | fromImportAs  (intf : IntfId) (origName localName : String)

/-! ## Interface-level declarations -/

inductive Decl : Type where
  -- Type declarations
  | typeDef        (name : TypeId) (ty : TypeExpr)
  | typeOpaque     (name : TypeId) (ty : TypeExpr)
  | typeBranded    (name : TypeId) (ty : TypeExpr)
  -- Constants
  | constDef       (name : VarId) (val : Expr)
  -- Functions (procedures: non-blocking)
  | funcDef        (name : VarId) (formals : List FormalParam)
                   (ret : TypeExpr) (body : Stmt)
  | funcExternal   (name : VarId) (formals : List FormalParam)
                   (ret : TypeExpr)
  -- Tasks (may block: send/recv/probe)
  | taskDef        (name : VarId) (formals : List FormalParam)
                   (ret : TypeExpr) (body : Stmt)
  | taskExternal   (name : VarId) (formals : List FormalParam)
                   (ret : TypeExpr)
  -- Contracts
  | assume_        (name : String) (desc : String)
  | guarantee      (name : String) (desc : String)
  | invariant      (name : String) (desc : String)
  -- Ghost
  | ghostVar       (name : VarId) (ty : TypeExpr)
  -- Reveal (in interfaces)
  | reveal         (name : TypeId) (ty : TypeExpr)
  | revealPartial  (name : TypeId) (ty : TypeExpr)
  -- Reveal with process body (in modules)
  | revealProcess  (name : TypeId) (blocks : List ProcessBlock)
  -- Abstraction (multi-level representation)
  | abstraction    (concrete : String) (abstract : String)
                   (alphaName : String) (gammaName : String)

/-! ## Top-level constructs -/

inductive TopLevel : Type where
  | interface_     (name : IntfId)
                   (imports : List ImportDecl)
                   (decls : List Decl)
  | module_        (name : ModuleId)
                   (exports : List IntfId)
                   (imports : List ImportDecl)
                   (body : List Decl)
  | genericInterface (name : IntfId)
                     (params : List GenericParam)
                     (imports : List ImportDecl)
                     (decls : List Decl)
  | genericModule    (name : ModuleId)
                     (params : List GenericParam)
                     (exports : List IntfId)
                     (imports : List ImportDecl)
                     (body : List Decl)
  | interfaceInst    (name : IntfId)
                     (generic : IntfId)
                     (actuals : List Expr)
  | moduleExtends    (name : ModuleId)
                     (parent : ModuleId)
                     (replacements : List SubcellStmt)

/-! ## Abstraction declarations (multi-level representation) -/

/-- A guarantee clause in an abstraction declaration -/
structure GuaranteeClause where
  name : String
  body : Expr

/-- An abstraction declaration relates a concrete process type to an
    abstract process type through alpha/gamma maps. -/
structure AbstractionDecl where
  concreteIntf : IntfId
  concreteType : TypeId
  abstractIntf : IntfId
  abstractType : TypeId
  alphaFormals : List FormalParam
  alphaRet     : TypeExpr
  alphaBody    : Stmt
  gammaFormals : List FormalParam
  gammaRet     : TypeExpr
  gammaBody    : Stmt
  guarantees   : List GuaranteeClause

/-- A complete CAST-3 source file: `(cast3-file decl ...)` -/
structure Cast3File where
  decls : List TopLevel

end Cast3
