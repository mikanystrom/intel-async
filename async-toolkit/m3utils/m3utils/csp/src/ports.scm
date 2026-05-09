; Copyright (c) 2025 Intel Corporation.  All rights reserved.  See the file COPYRIGHT for more information.
; SPDX-License-Identifier: Apache-2.0

(define (get-portdef-type pdef)
  (cadddr pdef)
  )

(define (port-type-width ptype)
  (cond ((eq? 'node (car ptype)) (caddr ptype))

        ((and (eq? 'channel             (car  ptype))
              (eq? 'standard.channel.bd (cadr ptype)))
         (caaddr ptype))

        ;; CHP-3: boolean channel (BOOLEAN)
        ((and (eq? 'channel               (car  ptype))
              (eq? 'standard.channel.bool (cadr ptype)))
         1)

        ;; CHP-3: unbounded reference channel (DynamicInt.T)
        ((and (eq? 'channel              (car  ptype))
              (eq? 'standard.channel.ref (cadr ptype)))
         0)

        ;; CHP-3: record-typed channel — width is first element of width list
        ((and (eq? 'channel                 (car  ptype))
              (eq? 'standard.channel.record (cadr ptype)))
         (car (caddr ptype)))

        (else '*unknown-port-type*))
  )


(define (port-type-short ptype)
  (cond ((eq? 'node (car ptype))
         `(node ,(caddr ptype)))

        ((and (eq? 'channel             (car  ptype))
              (eq? 'standard.channel.bd (cadr ptype)))
         `(bd ,(caaddr ptype)))

        ;; CHP-3: boolean channel (BoolChan)
        ((and (eq? 'channel               (car  ptype))
              (eq? 'standard.channel.bool (cadr ptype)))
         '(bool 1))

        ;; CHP-3: unbounded reference channel (DynamicInt.T)
        ((and (eq? 'channel              (car  ptype))
              (eq? 'standard.channel.ref (cadr ptype)))
         '(ref 0))

        ;; CHP-3: record-typed channel
        ;; Width list is (total-bits rec-name).
        ((and (eq? 'channel                 (car  ptype))
              (eq? 'standard.channel.record (cadr ptype)))
         (let ((wlist (caddr ptype)))
           `(record ,(cadr wlist))))

        (else '*unknown-port-type*))
  )
