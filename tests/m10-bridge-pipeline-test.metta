;; =============================================================================
;; tests/m10-bridge-pipeline-test.metta
;; =============================================================================
;; Milestone 10 — Core WARMR -> WARMR_SURP_BRIDGE -> ISurp -> Ranking/Metrics
;; Verifies direct integration of core WARMR frequent patterns into the
;; unified surprisingness and competition-ranking pipeline without conjunction
;; expansion.
;; =============================================================================

;; TEST-AUX src/language-bias.metta
;; TEST-AUX src/canonicalize.metta
;; TEST-AUX src/support-calc.metta
;; TEST-AUX src/warmr.metta
;; TEST-AUX src/pruning.metta
;; TEST-AUX src/search-loop.metta
;; TEST-AUX src/output.metta
;; TEST-AUX src/evaluation/metrics.metta
;; TEST-AUX src/evaluation/ranking.metta
;; TEST-AUX src/surprisingness/surp.metta
;; TEST-AUX src/surprisingness/isurp/partitions.metta
;; TEST-AUX src/surprisingness/isurp/block-support.metta
;; TEST-AUX src/surprisingness/isurp/abstractness.metta
;; TEST-AUX src/surprisingness/isurp/equality-probability.metta
;; TEST-AUX src/surprisingness/isurp/independence-estimation.metta
;; TEST-AUX src/surprisingness/isurp/empirical-probability.metta
;; TEST-AUX src/surprisingness/isurp/interval.metta
;; TEST-AUX src/surprisingness/isurp/isurp.metta
;; TEST-AUX src/surprisingness/truth-values/empirical-truth.metta
;; TEST-AUX src/surprisingness/truth-values/estimated-truth.metta
;; TEST-AUX src/surprisingness/jsd/distributions.metta
;; TEST-AUX src/surprisingness/jsd/divergence.metta
;; TEST-AUX src/surprisingness/jsd/distance.metta
;; TEST-AUX src/surprisingness/surp-i.metta
;; TEST-AUX src/surprisingness/surp-ii.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker-keys.metta
;; TEST-AUX config/mm2-bias.metta

(INPUT MIN_SUPPORT 5)
(INPUT MAX_LENGTH 3)
(INPUT DATASET_ID ugly-sodaDrinker)
(configured_limits (min_support 5) (max_length 3))

(WARMR_SURP_BRIDGE TRUE)
(INPUT DB-SIZE 60)
(INPUT NORMALIZATION FALSE)
(SURP_METHOD isurp)
(RANK_BY isurp)

(EXPECTED-RESULT m10_bridge_search_done
  (warmr_search_status completed 3))

(EXPECTED-RESULT m10_bridge_metric_cand
  (eval_metric total_candidates 24))

(EXPECTED-RESULT m10_bridge_metric_warmr
  (eval_metric frequent_warmr_count 20))

(EXPECTED-RESULT m10_bridge_metric_conj_zero
  (eval_metric frequent_conj_count 0))

(EXPECTED-RESULT m10_bridge_metric_surp
  (eval_metric surp_eval_count 20))

(EXPECTED-RESULT m10_bridge_isurp_triple
  (unified_surp_result
    (method isurp)
    (pattern ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)))
    (support 5)
    (expected (1.2860082304526748e-6 3.858024691358025e-6))
    (actual 2.3148148148148147e-5)
    (score 1.9290123456790123e-5)
    (config (db_size 60) (norm FALSE))
    (status ok)))

(EXPECTED-RESULT m10_bridge_rank_top
  (ranked_pattern 1 isurp ((Inheritance (var 0) human) (Inheritance (var 0) man)) 0.001851851851851852 (support 10)))

(EXPECTED-RESULT m10_bridge_rank_triple
  (ranked_pattern 10 isurp ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 1.9290123456790123e-5 (support 5)))
