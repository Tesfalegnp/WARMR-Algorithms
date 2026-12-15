;; =============================================================================
;; tests/m1-semantics-test.metta
;; =============================================================================
;; Milestone 1 — Shared Semantics & Comparison Harness Test Suite
;;
;; Verifies:
;;   1. Task.pdf Family Example:
;;        (Parent Abel Hana), (Parent Hana Sami), (Parent Hana Lidiya),
;;        (Parent Bereket Sara), (Parent Sara Noah)
;;      For (Parent $x $y) AND (Parent $y $z):
;;        - 3 complete substitutions:
;;            (Abel, Hana, Sami), (Abel, Hana, Lidiya), (Bereket, Sara, Noah)
;;        - 2 distinct key bindings for key Parent(X, Y):
;;            (Abel, Hana), (Bereket, Sara), denominator 5, relative 0.4
;;        - 2 distinct key bindings for key positive_example(X):
;;            Abel, Bereket, denominator 7
;;   2. Shared pattern normalization from both comma-conjunctions and list bodies
;;      including arbitrary-length duplicate literal removal.
;;   3. Zero-support pattern and empty key domain safety.
;; =============================================================================

;; TEST-AUX benchmarks/task-family.metta
;; TEST-AUX src/canonicalize.metta
;; TEST-AUX src/evaluation/comparison.metta

(TRACK_WITNESSES TRUE)

;; Key definitions
(define_key_spec key_parent_xy (Parent (var 0) (var 1)) (pair (var 0) (var 1)))
(define_key_spec key_person_x (positive_example (var 0)) (var 0))
(define_key_spec key_empty (nonexistent_key (var 0)) (var 0))

;; Pattern normalization tests (comma form, list form, 3-literal duplicate)
(normalize_shared_pattern p_comma (, (Parent $x $y) (Parent $y $z)))
(normalize_shared_pattern p_comma_inh (, (Inheritance $x ugly) (Inheritance $x man)))
(normalize_shared_pattern p_list ((Parent (var 2) (var 3)) (Parent (var 1) (var 2))))
(normalize_shared_pattern p_dup3 ((Parent (var 5) (var 6)) (Parent (var 0) (var 5)) (Parent (var 5) (var 6))))

;; Canonicalization arbitrary-length duplicate test via src/canonicalize.metta
(canonicalize_query q_dup3 ((Parent (var 5) (var 6)) (Parent (var 0) (var 5)) (Parent (var 5) (var 6))))

;; Dual-support evaluations
(eval_pattern_dual q_grandparent_parentkey key_parent_xy
  ((Parent (var 0) (var 1)) (Parent (var 1) (var 2)))
  (tuple (var 0) (var 1) (var 2)))

(eval_pattern_dual q_grandparent_personkey key_person_x
  ((Parent (var 0) (var 1)) (Parent (var 1) (var 2)))
  (tuple (var 0) (var 1) (var 2)))

;; Zero-support pattern
(eval_pattern_dual q_zero key_parent_xy
  ((Parent (var 0) (var 1)) (Parent (var 1) UnknownPerson))
  (tuple (var 0) (var 1)))

;; Empty key domain check
(eval_pattern_dual q_empty_domain key_empty
  ((Parent (var 0) (var 1)))
  (tuple (var 0) (var 1)))

;; =============================================================================
;; Assertions
;; =============================================================================

;; 1. Key domain sizes
(EXPECTED-RESULT key-domain-parent (key_domain_size key_parent_xy 5))
(EXPECTED-RESULT key-domain-person (key_domain_size key_person_x 7))
(EXPECTED-RESULT key-domain-empty (key_domain_size key_empty 0))

;; 2. Pattern normalization
(EXPECTED-RESULT norm-comma (normalized_shared_pattern p_comma ((Parent (var 0) (var 1)) (Parent (var 1) (var 2))) 2))
(EXPECTED-RESULT norm-comma-inh (normalized_shared_pattern p_comma_inh ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) 2))
(EXPECTED-RESULT norm-list (normalized_shared_pattern p_list ((Parent (var 0) (var 1)) (Parent (var 1) (var 2))) 2))
(EXPECTED-RESULT norm-dup3 (normalized_shared_pattern p_dup3 ((Parent (var 0) (var 1)) (Parent (var 1) (var 2))) 2))
(EXPECTED-RESULT canon-dup3 (canonical_query_result q_dup3 ((Parent (var 0) (var 1)) (Parent (var 1) (var 2)))))

;; 3. Complete substitutions (3 tuples) vs Distinct key bindings (2 bindings)
(EXPECTED-RESULT subst-1 (complete_substitution q_grandparent_parentkey (tuple Abel Hana Sami)))
(EXPECTED-RESULT subst-2 (complete_substitution q_grandparent_parentkey (tuple Abel Hana Lidiya)))
(EXPECTED-RESULT subst-3 (complete_substitution q_grandparent_parentkey (tuple Bereket Sara Noah)))

(EXPECTED-RESULT key-bind-parent-1 (distinct_key_binding q_grandparent_parentkey (pair Abel Hana)))
(EXPECTED-RESULT key-bind-parent-2 (distinct_key_binding q_grandparent_parentkey (pair Bereket Sara)))
(EXPECTED-RESULT key-bind-person-1 (distinct_key_binding q_grandparent_personkey Abel))
(EXPECTED-RESULT key-bind-person-2 (distinct_key_binding q_grandparent_personkey Bereket))

;; 4. Dual support counts strictly separated
(EXPECTED-RESULT parentkey-complete (complete_match_count q_grandparent_parentkey 3))
(EXPECTED-RESULT parentkey-distinct (distinct_key_support q_grandparent_parentkey 2))
(EXPECTED-RESULT parentkey-rel-f64 (relative_key_support q_grandparent_parentkey 0.4))
(EXPECTED-RESULT parentkey-record (comparison_pattern_record (id q_grandparent_parentkey) (key_id key_parent_xy) (pattern ((Parent (var 0) (var 1)) (Parent (var 1) (var 2)))) (length 2) (complete_matches 3) (distinct_key_support 2) (key_domain_size 5) (relative_support 0.4)))

(EXPECTED-RESULT personkey-complete (complete_match_count q_grandparent_personkey 3))
(EXPECTED-RESULT personkey-distinct (distinct_key_support q_grandparent_personkey 2))
(EXPECTED-RESULT personkey-ratio (relative_support_ratio q_grandparent_personkey 2 7))

;; 5. Zero-support and empty-domain edge cases
(EXPECTED-RESULT zero-complete (complete_match_count q_zero 0))
(EXPECTED-RESULT zero-distinct (distinct_key_support q_zero 0))
(EXPECTED-RESULT zero-rel (relative_key_support q_zero 0.0))

(EXPECTED-RESULT empty-complete (complete_match_count q_empty_domain 5))
(EXPECTED-RESULT empty-distinct (distinct_key_support q_empty_domain 0))
(EXPECTED-RESULT empty-rel (relative_key_support q_empty_domain 0.0))
