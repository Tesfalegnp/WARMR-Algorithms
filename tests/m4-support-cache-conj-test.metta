;; =============================================================================
;; tests/m4-support-cache-conj-test.metta
;; =============================================================================
;; Milestone 4 — Conjunction Expansion & Mode-Scoped Cache Test
;;
;; Verifies:
;;   1. Conjunction expansion with (SUPPORT_CACHE TRUE) produces identical
;;      frequent patterns to uncached execution (MM2 ugly-sodaDrinker L1..L3).
;;   2. Cached entry includes support mode in key so complete_match (3) and
;;      key_projected (2) on Parent(X,Y)^Parent(Y,Z) never collide.
;;   3. Standalone (conj_cached_eval_req ...) hits existing cache populated
;;      or pre-warmed under the active CACHE_RUN_ID, incrementing hit counter.
;;   4. SUPPORT_CACHE_INVALIDATE clears old cache entries cleanly.
;; =============================================================================

;; TEST-AUX src/language-bias.metta
;; TEST-AUX src/conjunction/connectedness.metta
;; TEST-AUX src/conjunction/conjunction-support.metta
;; TEST-AUX src/conjunction/conjunction-expansion.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker-keys.metta

(Parent Abel Hana)
(Parent Hana Sami)
(Parent Hana Lidiya)
(Parent Bereket Sara)
(Parent Sara Noah)
(positive_example Abel)
(positive_example Hana)
(positive_example Bereket)
(positive_example Sara)

(modeh positive_example ((+ person)))
(modeb Inheritance ((+ person) (# concept)))
(determination positive_example Inheritance)
(type_constant concept human)
(type_constant concept man)
(type_constant concept woman)
(type_constant concept ugly)
(type_constant concept sodaDrinker)

(INPUT MIN_SUPPORT 5)
(INPUT MAX_LENGTH 3)
(CONJ_SUPPORT_MODE key_projected)
(CONJ_KEY_PRED positive_example)
(CONJ_USE_BIAS TRUE)
(CE_DROP_ABSTRACT TRUE)

(SUPPORT_CACHE TRUE)
(CACHE_RUN_ID m4_conj_run)
(SUPPORT_CACHE_INVALIDATE obsolete_scope)

;; Obsolete entry should be cleared at c006
(support_cache obsolete_scope key_projected (var 0) ((Inheritance (var 0) man)) 999)

;; Entry for DIFFERENT mode (complete_match = 3) must coexist cleanly with key_projected (2)
(support_cache m4_conj_run complete_match (var 0) ((Parent (var 0) (var 1)) (Parent (var 1) (var 2))) 3)

;; Pre-warmed entry for key_projected standalone duplicate request hit test
(support_cache m4_conj_run key_projected (var 0) ((Parent (var 0) (var 1)) (Parent (var 1) (var 2))) 2)
(conj_cached_eval_req req_parent_dup 2 ((Parent (var 0) (var 1)) (Parent (var 1) (var 2))) (var 0))

;; Standalone request that misses cache, runs count, and stores result
(conj_cached_eval_req req_parent_l1 1 ((Parent (var 0) (var 1))) (var 0))

;; Verify identical frequent patterns from cached expansion
(EXPECTED-RESULT c-l1-human (conj_frequent_pattern 1 ((Inheritance (var 0) human)) 20))
(EXPECTED-RESULT c-l2-man-ugly (conj_frequent_pattern 2 ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) 5))
(EXPECTED-RESULT c-l3-man-ugly-soda (conj_frequent_pattern 3 ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 5))

;; Verify cache populated for expanded L3 pattern
(EXPECTED-RESULT c-stored-l3
  (support_cache m4_conj_run key_projected (var 0) ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 5))

;; Verify mode isolation and standalone hit/miss resolution
(EXPECTED-RESULT c-mode-cm (support_cache m4_conj_run complete_match (var 0) ((Parent (var 0) (var 1)) (Parent (var 1) (var 2))) 3))
(EXPECTED-RESULT c-req-dup (conj_cached_result req_parent_dup 2))
(EXPECTED-RESULT c-req-l1  (conj_cached_result req_parent_l1 4))
(EXPECTED-RESULT c-stored-p (support_cache m4_conj_run key_projected (var 0) ((Parent (var 0) (var 1))) 4))

;; TEST-ABSENT (support_cache obsolete_scope key_projected (var 0) ((Inheritance (var 0) man)) 999)
