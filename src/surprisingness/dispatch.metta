;; =============================================================================
;; src/compatibility/surp/mm2-surp-dispatch.metta
;; =============================================================================
;; Purpose:
;;   Surprisingness dispatcher and input normalization for WARMR's MM2
;;   compatibility mode. Supports `none`, `isurp`, `isurp-old`, and `jsd`.
;; =============================================================================

(DEF do-surp-fn
    (, (do-surp)
       (INPUT SURP-MODE $mode)
       (DEF do-surp-input-fn $input-p $input-t)
       (DEF do-surp-result-fn $mode $result-p $result-t))
    (O
        (- (do-surp))
        (+ (exec (surp s001 materialize-surp-inputs) $input-p $input-t))
        (+ (exec (surp s930 collect-surp-result) $result-p $result-t))))

(DEF do-surp-fn
    (, (do-surp)
       (INPUT SURP-MODE none))
    (O
        (- (do-surp))))

(DEF do-surp-input-fn
    (, (expanded-conjunct $size $indexed-pattern $support))
    (O
        (+ (INPUT INDEXED-PATTERN ($indexed-pattern $support)))))

(DEF do-surp-result-fn
    isurp-old
    (, (isurp-old-of $pattern-id $pattern $score))
    (O
        (+ (surprisingness-of isurp-old $pattern-id $score))))

(DEF do-surp-result-fn
    isurp
    (, (isurp-of $pattern-id $score))
    (O
        (+ (surprisingness-of isurp $pattern-id $score))))

(DEF do-surp-result-fn
    jsd
    (, (jsd-surp-of $pattern-id $score))
    (O
        (+ (surprisingness-of jsd $pattern-id $score))))

;; Normalize standalone raw comma pattern
(exec (surp s020 index-pattern)
    (, (INPUT PATTERN ($raw-pattern $support)))
    (O
        (pure
            (isurp-pattern $indexed-pattern $support)
            $indexed-pattern
            (cdr-atom
                (vars_to_indices (' $raw-pattern))))))

;; Integrated indexed patterns
(exec (surp s020 accept-indexed-isurp-pattern)
    (, (INPUT SURP-MODE isurp)
       (INPUT INDEXED-PATTERN ($indexed-pattern $support)))
    (, (isurp-pattern $indexed-pattern $support)))

(exec (surp s020 accept-indexed-jsd-pattern)
    (, (INPUT SURP-MODE jsd)
       (INPUT INDEXED-PATTERN ($indexed-pattern $support)))
    (, (isurp-pattern $indexed-pattern $support)))

(exec (surp s022 expose-indexed-pattern)
    (, (isurp-pattern $pattern $support))
    (, (indexed-pattern $pattern)))
