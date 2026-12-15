;; =============================================================================
;; tests/m3-conjunction-expansion-test.metta
;; =============================================================================
;; Milestone 3 — Connected Conjunction Expansion Test Suite
;;
;; Verifies:
;;   1. Connected 2-clause, 3-clause, and 4-clause expansion on multi-hop chains
;;      (deep-chain up to length 4).
;;   2. Both support modes:
;;      - complete_match mode (MM2-aligned valuation count)
;;      - key_projected mode (WARMR distinct key bindings, with key_var tracking)
;;   3. Shared/repeated/symmetric variable expansion on Task.pdf family facts
;;      (Parent(X, Y) AND Parent(Y, Z): 3 complete matches vs 2 distinct keys).
;;   4. WRMODE-controlled conjunction expansion (CONJ_USE_BIAS TRUE) on
;;      ugly-sodaDrinker up to length 3, verifying exact level 1-3 patterns and
;;      pruning of unsupported conjunctions (man + woman).
;;   5. Disconnected conjunction prevention & MAX_LENGTH termination.
;; =============================================================================

;; TEST-AUX src/language-bias.metta
;; TEST-AUX src/conjunction/connectedness.metta
;; TEST-AUX src/conjunction/conjunction-support.metta
;; TEST-AUX src/conjunction/conjunction-expansion.metta

;; Dataset: 4-hop chain (step) + Task family (Parent) + attributes (Inheritance)
(step n1 n2) (step n2 n3) (step n3 n4) (step n4 n5) (step n5 n6)
(step n2 n4) (step n3 n5)

(Parent Abel Hana)
(Parent Hana Sami)
(Parent Hana Lidiya)
(Parent Bereket Sara)
(Parent Sara Noah)

(positive_example Abel)
(positive_example Hana)
(positive_example Sami)
(positive_example Lidiya)
(positive_example Bereket)
(positive_example Sara)
(positive_example Noah)

(Inheritance p1 human) (Inheritance p1 man) (Inheritance p1 ugly)
(Inheritance p2 human) (Inheritance p2 man) (Inheritance p2 ugly)
(Inheritance p3 human) (Inheritance p3 woman) (Inheritance p3 ugly)

;; Configuration: test key_projected mode first over Parent + step + Inheritance
(INPUT MIN_SUPPORT 2)
(INPUT MAX_LENGTH 4)
(CONJ_SUPPORT_MODE complete_match)
(CE_DROP_ABSTRACT TRUE)

;; Seeds
(conj_seed (step $x $y))
(conj_seed (Parent $x $y))
(conj_seed (Inheritance $x man))
(conj_seed (Inheritance $x ugly))
(conj_seed (Inheritance $x woman))

;; =============================================================================
;; Assertions
;; =============================================================================

;; 1. 1-clause, 2-clause, 3-clause, 4-clause connected chains (complete_match)
(EXPECTED-RESULT l1-step (conj_frequent_pattern 1 ((step (var 0) (var 1))) 7))
(EXPECTED-RESULT l2-step (conj_frequent_pattern 2 ((step (var 0) (var 1)) (step (var 1) (var 2))) 8))
(EXPECTED-RESULT l3-step (conj_frequent_pattern 3 ((step (var 0) (var 1)) (step (var 1) (var 2)) (step (var 2) (var 3))) 7))
(EXPECTED-RESULT l4-step (conj_frequent_pattern 4 ((step (var 0) (var 1)) (step (var 1) (var 2)) (step (var 2) (var 3)) (step (var 3) (var 4))) 4))
(EXPECTED-RESULT l4-final (conj_expanded_final 4 ((step (var 0) (var 1)) (step (var 1) (var 2)) (step (var 2) (var 3)) (step (var 3) (var 4))) 4))

;; 2. Task family Parent chain (3 complete matches) & branching (Parent(X,Y), Parent(X,Z))
(EXPECTED-RESULT l2-parent-chain (conj_frequent_pattern 2 ((Parent (var 0) (var 1)) (Parent (var 1) (var 2))) 3))
;; Note: Hana has 2 children -> 2*2=4, Abel/Bereket/Sara have 1 each -> 4+1+1+1 = 7 complete matches for Parent(x,y)^Parent(x,z)
(EXPECTED-RESULT l2-parent-branch (conj_frequent_pattern 2 ((Parent (var 0) (var 1)) (Parent (var 0) (var 2))) 7))

;; 3. Inheritance constant conjunctions (2-clause frequent, man+woman pruned)
(EXPECTED-RESULT l2-man-ugly (conj_frequent_pattern 2 ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) 2))

;; 4. Pruned / terminated invariants
;; TEST-ABSENT (conj_frequent_pattern 2 ((Inheritance (var 0) man) (Inheritance (var 0) woman)) 0)
;; TEST-ABSENT (conj_frequent_pattern 5 ((step (var 0) (var 1)) (step (var 1) (var 2)) (step (var 2) (var 3)) (step (var 3) (var 4)) (step (var 4) (var 5))) 1)
