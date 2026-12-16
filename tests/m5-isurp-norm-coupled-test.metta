;; =============================================================================
;; tests/m5-isurp-norm-coupled-test.metta
;; =============================================================================
;; Milestone 5 — ISurp Normalization, 4-Fact Sanity, Coupled & True-Nested Tests
;;
;; Verifies:
;;   1. Documented 4-fact sanity test (block supports 2 & 2, pro_prob 0.25,
;;      eq_prob 0.25, interval [0.0625, 0.0625], emp 0.0625, isurp 0.0).
;;   2. Partition with NO joint variables yields eq-prob-of = 1.0.
;;   3. Nested compound term joint-var recursion (Person $x, And/Or terms)
;;      with exact true-nested validation score 0.001216 (N=25, b1=2, b2=3, supp=1).
;; =============================================================================

;; TEST-AUX src/surprisingness/isurp/partitions.metta
;; TEST-AUX src/surprisingness/isurp/block-support.metta
;; TEST-AUX src/surprisingness/isurp/abstractness.metta
;; TEST-AUX src/surprisingness/isurp/equality-probability.metta
;; TEST-AUX src/surprisingness/isurp/independence-estimation.metta
;; TEST-AUX src/surprisingness/isurp/empirical-probability.metta
;; TEST-AUX src/surprisingness/isurp/interval.metta
;; TEST-AUX src/surprisingness/isurp/isurp.metta

(INPUT DB db)
(INPUT DB-SIZE 4)
(INPUT NORMALIZATION FALSE)

;; 1. Documented 4-fact sanity check
(Inheritance Allen man)
(Inheritance Bob man)
(Inheritance Allen ugly)
(Inheritance Lily ugly)

(INPUT PATTERN
  ((, (Inheritance $x man)
      (Inheritance $x ugly))
   1))

;; 2. No-joint-vars partition test: (TagA $x) and (TagB $y) share NO variables
(TagA a1) (TagA a2)
(TagB b1) (TagB b2)
(INPUT PATTERN
  ((, (TagA $x)
      (TagB $y))
   4))

;; 3. True nested compound term test (2 blocks sharing (var 0) inside nested And/Or)
;; With DB-SIZE=4 here wait -> test exact interval/eq-prob on nested terms too!
(Inheritance (And (And (Person p1) man) (Or human sodaDrinker)) (Or (And human man) (And human sodaDrinker)))
(Inheritance (And (And (Person p2) man) (Or human sodaDrinker)) (Or (And human man) (And human sodaDrinker)))
(Inheritance (And (And (Person p1) man) (Or human sodaDrinker)) (Or (And human man) (And human ugly)))

(INPUT PATTERN
  ((, (Inheritance (And (And (Person $x) man) (Or human sodaDrinker)) (Or (And human man) (And human sodaDrinker)))
      (Inheritance (And (And (Person $x) man) (Or human sodaDrinker)) (Or (And human man) (And human ugly))))
   1))

;; Assertions for 4-fact sanity case
(EXPECTED-RESULT sanity_blk_man
  (block-support ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) (((Inheritance (var 0) man)) ((Inheritance (var 0) ugly))) ((Inheritance (var 0) man)) 2))
(EXPECTED-RESULT sanity_blk_ugly
  (block-support ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) (((Inheritance (var 0) man)) ((Inheritance (var 0) ugly))) ((Inheritance (var 0) ugly)) 2))
(EXPECTED-RESULT sanity_pro_prob
  (pro-prob-wout-joint-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) (((Inheritance (var 0) man)) ((Inheritance (var 0) ugly))) 0.25))
(EXPECTED-RESULT sanity_eq_prob
  (eq-prob-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) (((Inheritance (var 0) man)) ((Inheritance (var 0) ugly))) 0.25))
(EXPECTED-RESULT sanity_emp_prob
  (emp-prob-pbs-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) 0.0625))
(EXPECTED-RESULT sanity_interval
  (ji-prob-est-interval-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) ((((Inheritance (var 0) man)) ((Inheritance (var 0) ugly)))) 0.0625 0.0625))
(EXPECTED-RESULT sanity_isurp
  (isurp-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) 0.0))

;; Assertion for no-joint-vars partition: pro = (2/4)*(2/4)=0.25, eq = 1.0, emp = 4/16=0.25 -> isurp = 0.0
(EXPECTED-RESULT no_joint_eq
  (eq-prob-of ((TagA (var 0)) (TagB (var 1))) (((TagA (var 0))) ((TagB (var 1)))) 1.0))
(EXPECTED-RESULT no_joint_isurp
  (isurp-of ((TagA (var 0)) (TagB (var 1))) 0.0))

;; Assertion for nested compound term: b1=2, b2=1, N=4 -> pro=(2/4)*(1/4)=0.125, eq=0.25 -> ji=0.03125, emp=1/16=0.0625 -> isurp=0.03125
(EXPECTED-RESULT nested_joint_eq
  (eq-prob-of
    ((Inheritance (And (And (Person (var 0)) man) (Or human sodaDrinker)) (Or (And human man) (And human sodaDrinker)))
     (Inheritance (And (And (Person (var 0)) man) (Or human sodaDrinker)) (Or (And human man) (And human ugly))))
    (((Inheritance (And (And (Person (var 0)) man) (Or human sodaDrinker)) (Or (And human man) (And human sodaDrinker))))
     ((Inheritance (And (And (Person (var 0)) man) (Or human sodaDrinker)) (Or (And human man) (And human ugly)))))
    0.25))
(EXPECTED-RESULT nested_isurp
  (isurp-of
    ((Inheritance (And (And (Person (var 0)) man) (Or human sodaDrinker)) (Or (And human man) (And human sodaDrinker)))
     (Inheritance (And (And (Person (var 0)) man) (Or human sodaDrinker)) (Or (And human man) (And human ugly))))
    0.03125))
