;; =============================================================================
;; tests/m10-integrated-pipeline-test.metta
;; =============================================================================
;; Milestone 10 — Full End-to-End Integrated WARMR Pipeline
;; Verifies dataset + keys + bias -> core WARMR -> cached connected conjunction
;; expansion -> CONJ_SURP_AUTO all-method surprisingness -> deterministic ranking
;; by both `support` and `isurp` + pipeline summary metrics.
;; =============================================================================

;; TEST-AUX src/language-bias.metta
;; TEST-AUX src/canonicalize.metta
;; TEST-AUX src/support-calc.metta
;; TEST-AUX src/warmr.metta
;; TEST-AUX src/pruning.metta
;; TEST-AUX src/search-loop.metta
;; TEST-AUX src/output.metta
;; TEST-AUX src/conjunction/connectedness.metta
;; TEST-AUX src/conjunction/conjunction-support.metta
;; TEST-AUX src/conjunction/conjunction-expansion.metta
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

(SUPPORT_CACHE TRUE)
(CACHE_RUN_ID m10_int_run)

(CONJ_USE_BIAS TRUE)
(CONJ_SUPPORT_MODE key_projected)
(CONJ_KEY_PRED positive_example)

(CONJ_SURP_AUTO TRUE)
(INPUT DB-SIZE 60)
(INPUT NORMALIZATION FALSE)
(SURP_DENOM 20)
(SURP_METHOD all)

(RANK_BY isurp)
(RANK_BY support)

(EXPECTED-RESULT m10_int_warmr_triple
  (warmr_pattern
    (id (cand_l3 man ugly sodaDrinker))
    (length 3)
    (body ((Inheritance (var 0) (const man)) (Inheritance (var 0) (const ugly)) (Inheritance (var 0) (const sodaDrinker))))
    (absolute_support 5)
    (relative_support 5 20)
    (classification frequent)
    (dataset ugly-sodaDrinker)
    (min_support 5)))

(EXPECTED-RESULT m10_int_conj_triple
  (conj_frequent_pattern 3 ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 5))

(EXPECTED-RESULT m10_int_metrics_warmr
  (eval_metric frequent_warmr_count 20))

(EXPECTED-RESULT m10_int_metrics_conj
  (eval_metric frequent_conj_count 20))

(EXPECTED-RESULT m10_int_isurp_triple
  (unified_surp_result
    (method isurp)
    (pattern ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)))
    (support 5)
    (expected (1.2860082304526748e-6 3.858024691358025e-6))
    (actual 2.3148148148148147e-5)
    (score 1.9290123456790123e-5)
    (config (db_size 60) (norm FALSE))
    (status ok)))

(EXPECTED-RESULT m10_int_jsd_triple
  (unified_surp_result
    (method jsd)
    (pattern ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)))
    (support 5)
    (expected (STV 0 0.00027229280235977334))
    (actual (EMPTV 2.3148148148148147e-5 0.09963099630996311))
    (score 0.8507324751176143)
    (config (db_size 60) (jsd_bins 10) (divergence 0.7237457442197422))
    (status ok)))

(EXPECTED-RESULT m10_int_surpi_triple
  (unified_surp_result
    (method surprisingness-i)
    (pattern ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)))
    (support 0.25)
    (expected 0.125)
    (actual 0.25)
    (score 1.0)
    (config (prob_denom 20))
    (status ok)))

(EXPECTED-RESULT m10_int_rank_support_top
  (ranked_pattern 1 support ((Inheritance (var 0) human)) 20 (conj length 1)))

(EXPECTED-RESULT m10_int_rank_isurp_top
  (ranked_pattern 1 isurp ((Inheritance (var 0) man) (Inheritance (var 0) human)) 0.001851851851851852 (support 10)))

(EXPECTED-RESULT m10_int_rank_isurp_triple
  (ranked_pattern 10 isurp ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 1.9290123456790123e-5 (support 5)))
