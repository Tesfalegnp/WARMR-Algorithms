;; =============================================================================
;; tests/m4-support-cache-test.metta
;; =============================================================================
;; Milestone 4 — WARMR Support Cache Verification (support-calc.metta)
;;
;; Verifies:
;;   1. Cache hit on pre-warmed (support_cache ...) skips witness emission and
;;      returns identical candidate_support and candidate_relative_support.
;;   2. Cache miss evaluates via key witnesses and populates (support_cache ...)
;;      under the active CACHE_RUN_ID scope.
;;   3. Run-scoped isolation: a poisoned entry under another scope (stale_scope)
;;      never leaks into active run_m4_a.
;;   4. SUPPORT_CACHE_INVALIDATE removes entries in the invalidated scope.
;;   5. Hit and miss counters record exact (support_cache_hits run_m4_a 1) and
;;      (support_cache_misses run_m4_a 2), and restores candidate records cleanly.
;; =============================================================================

;; TEST-AUX src/support-calc.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker-keys.metta

(key_domain_pending_count)

(SUPPORT_CACHE TRUE)
(CACHE_RUN_ID run_m4_a)
(SUPPORT_CACHE_INVALIDATE wiped_scope)

;; Stale/invalidated entries that MUST NOT leak into run_m4_a
(support_cache other_scope key_projected (var 0) ((Inheritance (var 0) (const woman))) 999)
(support_cache wiped_scope key_projected (var 0) ((Inheritance (var 0) (const human))) 777)

;; Valid pre-warmed cache entry for run_m4_a (1 hit expected)
(support_cache run_m4_a key_projected (var 0) ((Inheritance (var 0) (const man))) 10)

;; Candidates: 1 hit (c_man), 2 misses (c_ugly, c_woman)
(candidate c_man 1 ((Inheritance (var 0) (const man))) (((var 0) person)) root)
(candidate_pending_eval c_man)

(candidate c_ugly 1 ((Inheritance (var 0) (const ugly))) (((var 0) person)) root)
(candidate_pending_eval c_ugly)

(candidate c_woman 1 ((Inheritance (var 0) (const woman))) (((var 0) person)) root)
(candidate_pending_eval c_woman)

;; Expected support & relative support (identical to uncached semantics)
(EXPECTED-RESULT hit_sup      (candidate_support c_man 10))
(EXPECTED-RESULT hit_rel      (candidate_relative_support c_man 10 20))
(EXPECTED-RESULT hit_cand     (candidate c_man 1 ((Inheritance (var 0) (const man))) (((var 0) person)) root))

(EXPECTED-RESULT miss_ugly    (candidate_support c_ugly 10))
(EXPECTED-RESULT miss_woman   (candidate_support c_woman 10))
(EXPECTED-RESULT stored_ugly  (support_cache run_m4_a key_projected (var 0) ((Inheritance (var 0) (const ugly))) 10))
(EXPECTED-RESULT stored_woman (support_cache run_m4_a key_projected (var 0) ((Inheritance (var 0) (const woman))) 10))

;; Run-scoped isolation & invalidation assertions
(EXPECTED-RESULT kept_other   (support_cache other_scope key_projected (var 0) ((Inheritance (var 0) (const woman))) 999))
;; TEST-ABSENT (support_cache wiped_scope key_projected (var 0) ((Inheritance (var 0) (const human))) 777)

;; Hit/miss counters
(EXPECTED-RESULT hit_cnt      (support_cache_hits run_m4_a 1))
(EXPECTED-RESULT miss_cnt     (support_cache_misses run_m4_a 2))
