;; =============================================================================
;; tests/m2-abstraction-specialization-test.metta
;; =============================================================================
;; Milestone 2 — Abstraction, Valuation, and Mode-Compatible Specialization Tests
;;
;; Verifies:
;;   1. Variable extraction across nested and multi-arity expressions.
;;   2. Valuation over relational & nested facts.
;;   3. Shallow abstraction of nested expression values.
;;   4. Valuation-driven specialization (constants, repeated vars, shallow trees).
;;   5. Strengthened WRMODE refinement:
;;      - Variable reuse (+), fresh output (-), flexible (±), constants (#)
;;      - Repeated variable within a literal: (parent (var 0) (var 0))
;;      - Symmetric/cyclic shared variables: (parent (var 0) (var 1)) (parent (var 1) (var 0))
;;      - Unary, binary, ternary, 4-ary refinements
;;      - Canonicalization & pool deduplication
;;      - Strict type/mode enforcement (disallowed types do not fire)
;; =============================================================================

;; TEST-AUX src/language-bias.metta
;; TEST-AUX src/abstraction/abstraction.metta
;; TEST-AUX src/abstraction/valuation.metta
;; TEST-AUX src/abstraction/specialization.metta
;; TEST-AUX src/canonicalize.metta

;; -----------------------------------------------------------------------------
;; 1. Sample Facts (Relational + Nested Expression)
;; -----------------------------------------------------------------------------
(Inheritance Allen man)
(Inheritance Allen (eval drink soda))
(Inheritance Bob (eval drink water))
(Parent Abel Hana)
(Parent Hana Abel)

(AUTO_SHALLOW_ABSTRACT TRUE)

;; -----------------------------------------------------------------------------
;; 2. Language Bias Declarations (including ± mode and multi-arity)
;; -----------------------------------------------------------------------------
(INPUT MIN_SUPPORT 1)
(INPUT MAX_LENGTH 3)

(modeh positive_example ((+ person)))
(modeb active ((+ person)))
(mode_slot active 1 (+ person))
(determination positive_example active)

(modeb parent ((± person) (± person)))
(mode_slot parent 1 (± person))
(mode_slot parent 2 (± person))
(determination positive_example parent)

(modeb trait ((+ person) (# attr)))
(mode_slot trait 1 (+ person))
(mode_slot trait 2 (# attr))
(determination positive_example trait)
(type_constant attr man)

(modeb transfer ((+ person) (+ person) (# bank)))
(mode_slot transfer 1 (+ person))
(mode_slot transfer 2 (+ person))
(mode_slot transfer 3 (# bank))
(determination positive_example transfer)
(type_constant bank chase)

(modeb audit ((+ person) (# act) (# dev) (# st)))
(mode_slot audit 1 (+ person))
(mode_slot audit 2 (# act))
(mode_slot audit 3 (# dev))
(mode_slot audit 4 (# st))
(determination positive_example audit)
(type_constant act login)
(type_constant dev web)
(type_constant st ok)

;; Disallowed type test: gene_only should NOT refine a person query
(modeb gene_flag ((+ gene)))
(mode_slot gene_flag 1 (+ gene))
(determination positive_example gene_flag)

;; -----------------------------------------------------------------------------
;; 3. Abstraction, Valuation & Specialization Requests
;; -----------------------------------------------------------------------------
(extract_vars_req ev1 (Inheritance $x (eval $y $z)))
(valuation_req val1 (Inheritance $x $y))
(specialize_from_valuation_req spec1 val1 (Inheritance $x $y))

;; Mode-directed refinement from ((parent (var 0) (var 1))) with two person vars
(refine_mode_req p_parent ((parent (var 0) (var 1))) (((var 0) person) ((var 1) person)) (var 2))

;; =============================================================================
;; Assertions
;; =============================================================================

;; A. Variable extraction
(EXPECTED-RESULT ev-list (extracted_var_list ev1 ((var 0) (var 1) (var 2))))
(EXPECTED-RESULT ev-path-x (extracted_var_path ev1 (root 1) (var 0)))
(EXPECTED-RESULT ev-path-y (extracted_var_path ev1 ((root 2) 1) (var 1)))
(EXPECTED-RESULT ev-path-z (extracted_var_path ev1 ((root 2) 2) (var 2)))

;; B. Valuation & Shallow Abstraction
(EXPECTED-RESULT val-man (valuation_binding val1 2 (var 1) man))
(EXPECTED-RESULT val-eval (valuation_binding val1 2 (var 1) (eval drink soda)))
(EXPECTED-RESULT val-var (valuation_binding val1 2 (var 1) (var 1)))
(EXPECTED-RESULT shallow-eval (shallow_abstraction_binding val1 2 (var 1) (eval (var (1 1)) (var (1 2)))))

;; C. Data-driven specialization (constant, repeated var, shallow nested)
(EXPECTED-RESULT spec-const (specialized_pattern spec1 ((Inheritance (var 0) man))))
(EXPECTED-RESULT spec-allen-man (specialized_pattern spec1 ((Inheritance Allen man))))
(EXPECTED-RESULT spec-repeat (specialized_pattern spec1 ((Inheritance (var 0) (var 0)))))
(EXPECTED-RESULT spec-shallow (specialized_pattern spec1 ((Inheritance (var 0) (eval (var 1) (var 2))))))

;; D. Language bias ± compilation
(EXPECTED-RESULT bias-pm-slot (valid_slot parent 1 input_or_output person))

;; E. Mode-directed refinement + canonicalization
;; Unary on var 0 and var 1 (note: sort-atom places arity-2 active before arity-3 parent, then alpha-normalizes)
(EXPECTED-RESULT ref-unary-0 (candidate_pool 2 ((active (var 0)) (parent (var 0) (var 1)))))
(EXPECTED-RESULT ref-unary-1 (candidate_pool 2 ((active (var 0)) (parent (var 1) (var 0)))))
;; Constant on var 1 (symbol 'trait' len 5 sorts before 'parent' len 6, then alpha-normalizes)
(EXPECTED-RESULT ref-const-1 (candidate_pool 2 ((trait (var 0) (const man)) (parent (var 1) (var 0)))))
;; Repeated variable via ±: (parent (var 0) (var 0)) and (parent (var 1) (var 1))
(EXPECTED-RESULT ref-repeat-0 (candidate_pool 2 ((parent (var 0) (var 0)) (parent (var 0) (var 1)))))
(EXPECTED-RESULT ref-repeat-1 (candidate_pool 2 ((parent (var 0) (var 1)) (parent (var 1) (var 1)))))
;; Cyclic/reverse shared variable: (parent (var 1) (var 0))
(EXPECTED-RESULT ref-cycle (candidate_pool 2 ((parent (var 0) (var 1)) (parent (var 1) (var 0)))))
;; Fresh variable chaining via ±: (parent (var 1) (var 2)) and (parent (var 2) (var 0))
(EXPECTED-RESULT ref-chain-fwd (candidate_pool 2 ((parent (var 0) (var 1)) (parent (var 1) (var 2)))))
(EXPECTED-RESULT ref-chain-bwd (candidate_pool 2 ((parent (var 0) (var 1)) (parent (var 2) (var 0)))))
;; Ternary (+, +, #)
(EXPECTED-RESULT ref-ternary (candidate_pool 2 ((parent (var 0) (var 1)) (transfer (var 0) (var 1) (const chase)))))
;; 4-ary (+, #, #, #) (arity-3 parent sorts before arity-5 audit)
(EXPECTED-RESULT ref-4ary (candidate_pool 2 ((parent (var 0) (var 1)) (audit (var 0) (const login) (const web) (const ok)))))

;; F. Duplicate elimination: adding (parent (var 0) (var 1)) again collapses to length 1!
(EXPECTED-RESULT ref-dedup-self (candidate_pool 1 ((parent (var 0) (var 1)))))

;; G. Type enforcement: gene_flag MUST NOT be generated for person variables
;; TEST-ABSENT (candidate_pool 2 ((gene_flag (var 0)) (parent (var 0) (var 1))))
