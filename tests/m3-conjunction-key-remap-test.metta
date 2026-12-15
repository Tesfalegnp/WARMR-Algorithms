;; =============================================================================
;; tests/m3-conjunction-key-remap-test.metta
;; =============================================================================
;; Milestone 3 — Key-Variable Remapping & CE_DROP_ABSTRACT Verification
;;
;; Verifies:
;;   1. In CONJ_SUPPORT_MODE key_projected, key_var tracks accurately across
;;      sort-atom + vars_to_indices when Child (len 5) sorts before Parent (len 6),
;;      so ((Child (var 0) (var 1)) (Parent (var 1) (var 0))) projects onto (var 1)
;;      (support = 2: {Abel, Sara}), NOT (var 0) (which has 3 values {Hana, Mia, Noah}).
;;   2. Task.pdf Parent(X,Y) ^ Parent(Y,Z) key_projected support = 2 ({Abel, Bereket})
;;      vs complete_match = 3, and Parent(X,Y) ^ Parent(X,Z) key_projected = 4 vs 7.
;;   3. CE_DROP_ABSTRACT TRUE prunes redundant 3-clause variable triangle
;;      ((rel (var 0) (var 1)) (rel (var 0) (var 2)) (rel (var 2) (var 1))).
;; =============================================================================

;; TEST-AUX src/language-bias.metta
;; TEST-AUX src/conjunction/connectedness.metta
;; TEST-AUX src/conjunction/conjunction-support.metta
;; TEST-AUX src/conjunction/conjunction-expansion.metta

(Parent Abel Hana)
(Parent Hana Sami)
(Parent Hana Lidiya)
(Parent Bereket Sara)
(Parent Sara Noah)

;; Child facts where col 0 has 3 values {Hana, Mia, Noah} while key col 1 = {Abel, Sara} (2 keys)
(Child Hana Abel)
(Child Mia Abel)
(Child Noah Sara)

(positive_example Abel)
(positive_example Hana)
(positive_example Sami)
(positive_example Lidiya)
(positive_example Bereket)
(positive_example Sara)
(positive_example Noah)
(positive_example Mia)

;; Triangle relation for CE_DROP_ABSTRACT test
(rel n1 n2) (rel n1 n3) (rel n3 n2)
(rel n4 n5) (rel n4 n6) (rel n6 n5)
(positive_example n1)
(positive_example n4)

(INPUT MIN_SUPPORT 2)
(INPUT MAX_LENGTH 3)
(CONJ_SUPPORT_MODE key_projected)
(CONJ_KEY_PRED positive_example)
(CONJ_USE_BIAS FALSE)
(CE_DROP_ABSTRACT TRUE)

(conj_seed (Parent $x $y))
(conj_seed (Child $x $y))
(conj_seed (rel $x $y))

;; 1. Task.pdf Parent key-projected counts
(EXPECTED-RESULT k-l1-parent       (conj_frequent_pattern 1 ((Parent (var 0) (var 1))) 4))
(EXPECTED-RESULT k-l2-parent-chain (conj_frequent_pattern 2 ((Parent (var 0) (var 1)) (Parent (var 1) (var 2))) 2))
(EXPECTED-RESULT k-l2-parent-br    (conj_frequent_pattern 2 ((Parent (var 0) (var 1)) (Parent (var 0) (var 2))) 4))

;; 2. Key-variable remapping across sort-atom (Child sorts before Parent -> key_var shifts 0 -> 1)
;; Wait: both Child seed (key=(var 0)) and Parent seed (key=(var 0)) expand with each other:
;; From Parent seed (key=(var 0)): ((Child (var 1) (var 0)) (Parent (var 0) (var 1))) -> (var 0) stays?
;; Check canonicalization: Child is first, its args are ((var 0) (var 1)), Parent becomes ((var 1) (var 0)), key_var -> (var 1) -> distinct keys {Abel, Sara} = 2!
(EXPECTED-RESULT k-l2-child-parent-kv (conj_frequent_pattern 2 ((Child (var 0) (var 1)) (Parent (var 1) (var 0))) 2))

;; 3. CE_DROP_ABSTRACT TRUE keeps 2-clause rel patterns but drops redundant 3-clause variable triangle
(EXPECTED-RESULT k-l2-rel (conj_frequent_pattern 2 ((rel (var 0) (var 1)) (rel (var 0) (var 2))) 2))
;; TEST-ABSENT (conj_frequent_pattern 3 ((rel (var 0) (var 1)) (rel (var 0) (var 2)) (rel (var 2) (var 1))) 2)
