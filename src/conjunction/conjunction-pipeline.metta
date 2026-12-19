;; =============================================================================
;; src/conjunction/conjunction-pipeline.metta
;; =============================================================================
;; Purpose:
;;   Integrated conjunction-mining and surprisingness-scoring pipeline for
;;   WARMR (`--compat mm2` / `INPUT COMPAT_MODE mm2`).
;;   Requires:
;;     src/conjunction/utils.metta
;;     src/conjunction/candidate-abstraction.metta
;;     src/conjunction/conjunction-expansion.metta
;;     src/surprisingness/dispatch.metta
;;     (and the selected surprisingness modules)
;;
;; Public requests:
;;   (run-frequent-pattern-miner $run-id $root-pattern)
;;   (run-pattern-miner $root-pattern)
;;
;; Public outputs:
;;   (frequent-pattern $pattern $support)                     [SURP-MODE none]
;;   (frequent-with-surprisingness $id $pattern $sup $score)  [SURP-MODE != none]
;; =============================================================================

(DEF frequent-pattern-miner-fn
  (, (run-frequent-pattern-miner $run-id $root-pattern)
     (DEF iterative-miner-fn $iter-p $iter-t)
     (DEF conjunction-expansion-fn $expand-p $expand-t))
  (O
    (- (run-frequent-pattern-miner $run-id $root-pattern))
    (+ (run-iterative-miner $run-id $root-pattern))
    (+ (conjunction-expansion $run-id))
    (+ (exec (freq f010 run-iterative-miner) $iter-p $iter-t))
    (+ (exec (freq f999 run-conjunction-expansion) $expand-p $expand-t))))

(DEF pattern-miner-fn
  (, (run-pattern-miner $root-pattern)
     (DEF frequent-pattern-miner-fn $freq-p $freq-t)
     (DEF do-surp-fn $surp-p $surp-t)
     (DEF collect-pattern-miner-result $collect-p $collect-t))
  (O
    (- (run-pattern-miner $root-pattern))
    (+ (run-frequent-pattern-miner pattern-miner $root-pattern))
    (+ (do-surp))
    (+ (exec (freq f000 materialize-pattern-miner-facts)
        (, $root-pattern)
        (O (+ (FACT $root-pattern)))))
    (+ (exec (freq f010 run-frequent-pattern-miner) $freq-p $freq-t))
    (+ (exec (surp s000 dispatch-surprisingness) $surp-p $surp-t))
    (+ (exec (surp s940 collect-pattern-miner-results) $collect-p $collect-t))))

(DEF collect-pattern-miner-result
  (, (expanded-conjunct $size $pattern-id $support)
     (surprisingness-of $mode $pattern-id $score))
  (O
    (pure
      (frequent-with-surprisingness $pattern-id $pattern $support $score)
      $pattern
      (indices_to_vars
        (cons , (' $pattern-id))))))

(DEF collect-pattern-miner-result
  (, (INPUT SURP-MODE none)
     (expanded-conjunct $size $pattern-id $support))
  (O
    (pure
      (frequent-pattern $pattern $support)
      $pattern
      (indices_to_vars
        (cons , (' $pattern-id))))))

;; Auto-launch when (INPUT COMPAT_MODE mm2) and (INPUT ROOT_PATTERN $root) are set
(exec (freq f000 auto-launch-mm2-compat)
  (, (INPUT COMPAT_MODE mm2)
     (INPUT ROOT_PATTERN $root)
     (DEF pattern-miner-fn $pm-p $pm-t))
  (O
    (+ (run-pattern-miner $root))
    (+ (exec (freq f001 run-pattern-miner) $pm-p $pm-t))))
