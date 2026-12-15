;; =============================================================================
;; tests/m3-conjunction-key-bias-test.metta
;; =============================================================================
;; Milestone 3 — WRMODE Language-Bias-Controlled Conjunction Expansion (MM2 Parity)
;;
;; Verifies:
;;   1. CONJ_USE_BIAS TRUE generates seeds directly from WRMODE declarations
;;      (modeh, modeb, determination, type_constant).
;;   2. Connected conjunction expansion in key_projected mode on ugly-sodaDrinker
;;      (MIN_SUPPORT 5, MAX_LENGTH 3) reproduces exact MM2 counts:
;;      L1 = 5 frequent patterns, L2 = 9, L3 = 6 (+ conj_expanded_final).
;;   3. Unsupported conjunctions (man + woman, ugly + woman + sodaDrinker)
;;      are pruned by MIN_SUPPORT.
;; =============================================================================

;; TEST-AUX src/language-bias.metta
;; TEST-AUX src/conjunction/connectedness.metta
;; TEST-AUX src/conjunction/conjunction-support.metta
;; TEST-AUX src/conjunction/conjunction-expansion.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker-keys.metta

;; Declarative language bias for ugly-sodaDrinker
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

;; Level 1 (5 frequent patterns)
(EXPECTED-RESULT u-l1-human (conj_frequent_pattern 1 ((Inheritance (var 0) human)) 20))
(EXPECTED-RESULT u-l1-man   (conj_frequent_pattern 1 ((Inheritance (var 0) man)) 10))
(EXPECTED-RESULT u-l1-woman (conj_frequent_pattern 1 ((Inheritance (var 0) woman)) 10))
(EXPECTED-RESULT u-l1-ugly  (conj_frequent_pattern 1 ((Inheritance (var 0) ugly)) 10))
(EXPECTED-RESULT u-l1-soda  (conj_frequent_pattern 1 ((Inheritance (var 0) sodaDrinker)) 10))

;; Level 2 (9 frequent patterns; sorted by symbol length then bytes: man<ugly<human<woman<sodaDrinker)
(EXPECTED-RESULT u-l2-man-human   (conj_frequent_pattern 2 ((Inheritance (var 0) man) (Inheritance (var 0) human)) 10))
(EXPECTED-RESULT u-l2-ugly-human  (conj_frequent_pattern 2 ((Inheritance (var 0) ugly) (Inheritance (var 0) human)) 10))
(EXPECTED-RESULT u-l2-human-woman (conj_frequent_pattern 2 ((Inheritance (var 0) human) (Inheritance (var 0) woman)) 10))
(EXPECTED-RESULT u-l2-human-soda  (conj_frequent_pattern 2 ((Inheritance (var 0) human) (Inheritance (var 0) sodaDrinker)) 10))
(EXPECTED-RESULT u-l2-man-ugly    (conj_frequent_pattern 2 ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) 5))
(EXPECTED-RESULT u-l2-man-soda    (conj_frequent_pattern 2 ((Inheritance (var 0) man) (Inheritance (var 0) sodaDrinker)) 5))
(EXPECTED-RESULT u-l2-ugly-woman  (conj_frequent_pattern 2 ((Inheritance (var 0) ugly) (Inheritance (var 0) woman)) 5))
(EXPECTED-RESULT u-l2-ugly-soda   (conj_frequent_pattern 2 ((Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 5))
(EXPECTED-RESULT u-l2-woman-soda  (conj_frequent_pattern 2 ((Inheritance (var 0) woman) (Inheritance (var 0) sodaDrinker)) 5))

;; Level 3 (6 frequent patterns + final markers)
(EXPECTED-RESULT u-l3-man-ugly-human   (conj_frequent_pattern 3 ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) human)) 5))
(EXPECTED-RESULT u-l3-man-ugly-soda    (conj_frequent_pattern 3 ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 5))
(EXPECTED-RESULT u-l3-man-human-soda   (conj_frequent_pattern 3 ((Inheritance (var 0) man) (Inheritance (var 0) human) (Inheritance (var 0) sodaDrinker)) 5))
(EXPECTED-RESULT u-l3-ugly-human-woman (conj_frequent_pattern 3 ((Inheritance (var 0) ugly) (Inheritance (var 0) human) (Inheritance (var 0) woman)) 5))
(EXPECTED-RESULT u-l3-ugly-human-soda  (conj_frequent_pattern 3 ((Inheritance (var 0) ugly) (Inheritance (var 0) human) (Inheritance (var 0) sodaDrinker)) 5))
(EXPECTED-RESULT u-l3-human-woman-soda (conj_frequent_pattern 3 ((Inheritance (var 0) human) (Inheritance (var 0) woman) (Inheritance (var 0) sodaDrinker)) 5))

(EXPECTED-RESULT u-l3-final
  (conj_expanded_final 3 ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 5))

;; TEST-ABSENT (conj_frequent_pattern 2 ((Inheritance (var 0) man) (Inheritance (var 0) woman)) 0)
;; TEST-ABSENT (conj_frequent_pattern 3 ((Inheritance (var 0) ugly) (Inheritance (var 0) woman) (Inheritance (var 0) sodaDrinker)) 0)
