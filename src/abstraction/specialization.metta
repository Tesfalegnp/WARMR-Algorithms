;; =============================================================================
;; src/abstraction/specialization.metta
;; =============================================================================
;; Purpose:
;;   Strengthened WARMR Candidate Refinement & Mode-Compatible Specialization.
;;
;; Capabilities:
;;   1. Generalized WRMODE Refinement (refine_mode_req <pid> <body> <types> <next_var>):
;;      Supports variable reuse across any typed variable in <types>, fresh
;;      output variable introduction (- and ±), repeated variables within a
;;      literal (e.g. (p (var 0) (var 0))), active constants (#), and arities 1..4.
;;      Emits (raw_candidate <cid> <new_len> <new_body> <new_types> <pid>) for
;;      downstream canonicalization (canonicalize.metta Stages 230..234).
;;   2. Intra-Literal / Template Specialization (specialize_literal_req <id> <lit> <types>):
;;      Specializes variables in a literal to constants (under #/± mode or
;;      unguarded mode) or equates two variables of compatible type (repeated vars).
;;
;; Priority Convention (warmr 190..228):
;;   Runs after language-bias (110..149) and valuation (170..179), and feeds
;;   canonicalize.metta (230..234).
;; =============================================================================

;; -----------------------------------------------------------------------------
;; 1. Generalized Mode-Directed 1-Literal Refinement
;; -----------------------------------------------------------------------------
;; Request: (refine_mode_req $pid $body $types (var $next_idx))
;; Note: $types is a list of ((var <i>) <type>) pairs, e.g. (((var 0) person) ((var 1) person)).

(exec (warmr 190 ref_unpack_meta)
  (, (refine_mode_req $pid $body $types (var $next)))
  (O (pure (ref_body_len $pid $len) $len (size-atom (' $body)))
     (pure (ref_next_plus1 $pid $n1) $n1 (i32_to_string (sum_i32 (i32_from_string $next) (i32_one))))
     (pure (ref_next_plus2 $pid $n2) $n2 (i32_to_string (sum_i32 (i32_from_string $next) (i32_from_string 2))))
     (+ (ref_walk_types $pid $types))))

;; Unroll typed variables from $types into (ref_existing_var $pid (var $i) $type)
(exec (warmr 191 ref_walk_types_step)
  (, (ref_walk_types $pid $remaining)
     (exec (warmr 191 ref_walk_types_step) $s $t))
  (O (pure (ref_type_head $pid $pair) $pair (car-atom (' $remaining)))
     (pure (ref_walk_types $pid $rest) $rest (cdr-atom (' $remaining)))
     (- (ref_walk_types $pid $remaining))
     (+ (exec (warmr 191 ref_walk_types_step) $s $t))))

(exec (warmr 192 ref_record_existing_var)
  (, (ref_type_head $pid ($var $type)))
  (O (+ (ref_existing_var $pid $var $type))
     (- (ref_type_head $pid ($var $type)))))

;; Mode-slot matching for arities 1..4 covering +, -, #, and ±.
;; Emit (ref_cand_lit $pid $new_lit $extra_types) -> stage 210 builds raw_candidate.

;; --- ARITY 1 ---
(exec (warmr 195 ref_a1_plus)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((+ $t0))))
  (O (+ (ref_cand_lit $pid ($pred $v0) ()))))

(exec (warmr 195 ref_a1_pm_exist)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((± $t0))))
  (O (+ (ref_cand_lit $pid ($pred $v0) ()))))

;; --- ARITY 2 ---
;; 2A: (+ t0) (# c1)
(exec (warmr 195 ref_a2_in_const)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((+ $t0) (# $t1)))
     (valid_constant $t1 $c1))
  (O (+ (ref_cand_lit $pid ($pred $v0 (const $c1)) ()))))

;; 2B: (# c0) (+ t1)
(exec (warmr 195 ref_a2_const_in)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v1 $t1)
     (allowed_body_predicate $kpred $pred ((# $t0) (+ $t1)))
     (valid_constant $t0 $c0))
  (O (+ (ref_cand_lit $pid ($pred (const $c0) $v1) ()))))

;; 2C: (+ t0) (- t1) -> fresh (var $next)
(exec (warmr 195 ref_a2_in_out)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((+ $t0) (- $t1))))
  (O (+ (ref_cand_lit $pid ($pred $v0 (var $next)) (((var $next) $t1))))))

;; 2D: (- t0) (+ t1) -> fresh (var $next)
(exec (warmr 195 ref_a2_out_in)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v1 $t1)
     (allowed_body_predicate $kpred $pred ((- $t0) (+ $t1))))
  (O (+ (ref_cand_lit $pid ($pred (var $next) $v1) (((var $next) $t0))))))

;; 2E: (+ t0) (+ t1) -> binds BOTH to any existing vars (covers shared & repeated vars p(X,X)!)
(exec (warmr 195 ref_a2_in_in)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (ref_existing_var $pid $v1 $t1)
     (allowed_body_predicate $kpred $pred ((+ $t0) (+ $t1))))
  (O (+ (ref_cand_lit $pid ($pred $v0 $v1) ()))))

;; 2F: (+ t0) (± t1) -> both existing $v1 (shared/repeated) AND fresh (var $next)
(exec (warmr 195 ref_a2_in_pm_exist)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (ref_existing_var $pid $v1 $t1)
     (allowed_body_predicate $kpred $pred ((+ $t0) (± $t1))))
  (O (+ (ref_cand_lit $pid ($pred $v0 $v1) ()))))

(exec (warmr 195 ref_a2_in_pm_fresh)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((+ $t0) (± $t1))))
  (O (+ (ref_cand_lit $pid ($pred $v0 (var $next)) (((var $next) $t1))))))

;; 2G: (± t0) (+ t1)
(exec (warmr 195 ref_a2_pm_in_exist)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (ref_existing_var $pid $v1 $t1)
     (allowed_body_predicate $kpred $pred ((± $t0) (+ $t1))))
  (O (+ (ref_cand_lit $pid ($pred $v0 $v1) ()))))

(exec (warmr 195 ref_a2_pm_in_fresh)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v1 $t1)
     (allowed_body_predicate $kpred $pred ((± $t0) (+ $t1))))
  (O (+ (ref_cand_lit $pid ($pred (var $next) $v1) (((var $next) $t0))))))

;; 2H: (± t0) (± t1) -> (existing, existing), (existing, fresh), (fresh, existing)
(exec (warmr 195 ref_a2_pm_pm_ee)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (ref_existing_var $pid $v1 $t1)
     (allowed_body_predicate $kpred $pred ((± $t0) (± $t1))))
  (O (+ (ref_cand_lit $pid ($pred $v0 $v1) ()))))

(exec (warmr 195 ref_a2_pm_pm_ef)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((± $t0) (± $t1))))
  (O (+ (ref_cand_lit $pid ($pred $v0 (var $next)) (((var $next) $t1))))))

(exec (warmr 195 ref_a2_pm_pm_fe)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v1 $t1)
     (allowed_body_predicate $kpred $pred ((± $t0) (± $t1))))
  (O (+ (ref_cand_lit $pid ($pred (var $next) $v1) (((var $next) $t0))))))

;; --- ARITY 3 ---
(exec (warmr 195 ref_a3_in_out_const)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((+ $t0) (- $t1) (# $t2)))
     (valid_constant $t2 $c2))
  (O (+ (ref_cand_lit $pid ($pred $v0 (var $next) (const $c2)) (((var $next) $t1))))))

(exec (warmr 195 ref_a3_in_in_const)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (ref_existing_var $pid $v1 $t1)
     (allowed_body_predicate $kpred $pred ((+ $t0) (+ $t1) (# $t2)))
     (valid_constant $t2 $c2))
  (O (+ (ref_cand_lit $pid ($pred $v0 $v1 (const $c2)) ()))))

(exec (warmr 195 ref_a3_in_in_in)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (ref_existing_var $pid $v1 $t1)
     (ref_existing_var $pid $v2 $t2)
     (allowed_body_predicate $kpred $pred ((+ $t0) (+ $t1) (+ $t2))))
  (O (+ (ref_cand_lit $pid ($pred $v0 $v1 $v2) ()))))

(exec (warmr 195 ref_a3_in_out_out)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_next_plus1 $pid $n1)
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((+ $t0) (- $t1) (- $t2))))
  (O (+ (ref_cand_lit $pid ($pred $v0 (var $next) (var $n1)) (((var $next) $t1) ((var $n1) $t2))))))

;; --- ARITY 4 ---
(exec (warmr 195 ref_a4_in_const3)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((+ $t0) (# $t1) (# $t2) (# $t3)))
     (valid_constant $t1 $c1)
     (valid_constant $t2 $c2)
     (valid_constant $t3 $c3))
  (O (+ (ref_cand_lit $pid ($pred $v0 (const $c1) (const $c2) (const $c3)) ()))))

(exec (warmr 195 ref_a4_in_out_const2)
  (, (refine_mode_req $pid $body $types (var $next))
     (ref_existing_var $pid $v0 $t0)
     (allowed_body_predicate $kpred $pred ((+ $t0) (- $t1) (# $t2) (# $t3)))
     (valid_constant $t2 $c2)
     (valid_constant $t3 $c3))
  (O (+ (ref_cand_lit $pid ($pred $v0 (var $next) (const $c2) (const $c3)) (((var $next) $t1))))))

;; Package emitted literal into raw_candidate for canonicalization at Stage 230
(exec (warmr 210 ref_build_raw_candidate)
  (, (refine_mode_req $pid $body $types $next_var)
     (ref_body_len $pid $len)
     (ref_cand_lit $pid $lit $extra_types))
  (O (pure (ref_raw_len $pid $lit $nl) $nl (i32_to_string (sum_i32 (i32_from_string $len) (i32_one))))
     (pure (ref_raw_body $pid $lit $nb) $nb (append (' ($body ($lit)))))
     (pure (ref_raw_types $pid $lit $nt) $nt (append (' ($types $extra_types))))
     (- (ref_cand_lit $pid $lit $extra_types))))

(exec (warmr 212 ref_emit_raw_candidate)
  (, (ref_raw_len $pid $lit $nl)
     (ref_raw_body $pid $lit $nb)
     (ref_raw_types $pid $lit $nt))
  (O (+ (raw_candidate (ref $pid $lit) $nl $nb $nt $pid))
     (- (ref_raw_len $pid $lit $nl))
     (- (ref_raw_body $pid $lit $nb))
     (- (ref_raw_types $pid $lit $nt))))

;; -----------------------------------------------------------------------------
;; 2. Intra-Literal / Valuation-Guided Specialization (MM2-style)
;; -----------------------------------------------------------------------------
;; Request: (specialize_from_valuation_req <sid> <val_id> <template>)
;; Specializes variables in <template> (arity 1..4) using valuation_binding
;; / shallow_abstraction_binding, optionally filtered by valid_constant when
;; (SPEC_BIAS_GUARD TRUE) is declared, and routes results to canonicalize_query.

(exec (warmr 196 spec_init)
  (, (specialize_from_valuation_req $sid $val_id $template))
  (O (pure (spec_tpl_idx $sid $val_id $idx) $idx (vars_to_indices (' $template)))
     (- (specialize_from_valuation_req $sid $val_id $template))))

;; Arity 1 template: ($p $s1)
(exec (warmr 198 spec_a1_val)
  (, (spec_tpl_idx $sid $val_id ($p (var $i1)))
     (valuation_binding $val_id 1 (var $i1) $b1))
  (O (+ (spec_raw_expr $sid (($p $b1))))))

;; Arity 2 template: ($p $s1 $s2)
(exec (warmr 198 spec_a2_val)
  (, (spec_tpl_idx $sid $val_id ($p (var $i1) (var $i2)))
     (valuation_binding $val_id 1 (var $i1) $b1)
     (valuation_binding $val_id 2 (var $i2) $b2))
  (O (+ (spec_raw_expr $sid (($p $b1 $b2))))))

;; Also allow variable equating in arity 2 when two slots had distinct vars
(exec (warmr 198 spec_a2_equate)
  (, (spec_tpl_idx $sid $val_id ($p (var $i1) (var $i2))))
  (O (+ (spec_raw_expr $sid (($p (var $i1) (var $i1)))))))

;; Arity 3 template: ($p $s1 $s2 $s3)
(exec (warmr 198 spec_a3_val)
  (, (spec_tpl_idx $sid $val_id ($p (var $i1) (var $i2) (var $i3)))
     (valuation_binding $val_id 1 (var $i1) $b1)
     (valuation_binding $val_id 2 (var $i2) $b2)
     (valuation_binding $val_id 3 (var $i3) $b3))
  (O (+ (spec_raw_expr $sid (($p $b1 $b2 $b3))))))

;; Shallow abstraction specialization for arity 2
(exec (warmr 198 spec_a2_shallow)
  (, (spec_tpl_idx $sid $val_id ($p (var $i1) (var $i2)))
     (shallow_abstraction_binding $val_id 1 (var $i1) $b1)
     (shallow_abstraction_binding $val_id 2 (var $i2) $b2))
  (O (+ (spec_raw_expr $sid (($p $b1 $b2))))))

;; Canonicalize specialized results via indices_to_vars -> vars_to_indices
;; so both (var i) and shallow split markers (var (i j)) alpha-normalize cleanly.
(exec (warmr 200 spec_to_vars)
  (, (spec_raw_expr $sid $expr))
  (O (pure (spec_as_vars $sid $as_vars) $as_vars (indices_to_vars (' $expr)))
     (- (spec_raw_expr $sid $expr))))

(exec (warmr 202 spec_normalize)
  (, (spec_as_vars $sid $as_vars))
  (O (pure (specialized_pattern $sid $canon) $canon (vars_to_indices (' $as_vars)))
     (- (spec_as_vars $sid $as_vars))))
