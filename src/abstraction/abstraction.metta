;; =============================================================================
;; src/abstraction/abstraction.metta
;; =============================================================================
;; Purpose:
;;   Variable extraction and shallow abstraction for WARMR + MM2 patterns.
;;   Supports arities 1..4 and nested S-expressions.
;;
;; Requests:
;;   - (extract_vars_req <id> <expr>)
;;       Emits (extracted_var_list <id> (<var>...)) and
;;       (extracted_var_path <id> <path> <var>) for each variable occurrence.
;;   - (shallow_abstract_req <id> <path> <var> <value>)
;;       Emits (shallow_abstraction_binding <id> <path> <var> <abstracted_value>).
;;
;; Priority Convention:
;;   - Variable extraction: warmr 160..164 (self-rescheduling recursive walker)
;;   - Shallow abstraction: warmr 179, 181 (runs after valuation 170..178
;;     and before specialization 190..228)
;; =============================================================================

;; -----------------------------------------------------------------------------
;; 1. Variable Extraction (indexed_vars_in_expr + recursive path walker)
;; -----------------------------------------------------------------------------
(exec (warmr 160 extract_vars_start)
  (, (extract_vars_req $id $expr))
  (O (pure (ev_indexed $id $idx) $idx (vars_to_indices (' $expr)))
     (- (extract_vars_req $id $expr))))

(exec (warmr 161 extract_vars_list_and_walk)
  (, (ev_indexed $id $idx)
     (DEF ev_walk_step_fn $wp $wt))
  (O (pure (extracted_var_list $id $vars) $vars (indexed_vars_in_expr (' $idx)))
     (+ (ev_walk $id root $idx))
     (+ (exec (warmr 162 ev_check_var_exp) $wp $wt))
     (- (ev_indexed $id $idx))))

(DEF ev_walk_step_fn
  (, (ev_walk $id $path $node)
     (DEF ev_dispatch_fn $dp $dt))
  (O (pure (ev_is_var $id $path $node $iv) $iv (i8_to_string (is_var (' $node))))
     (pure (ev_is_exp $id $path $node $ie) $ie (i8_to_string (is_exp (' $node))))
     (- (ev_walk $id $path $node))
     (+ (exec (warmr 163 ev_dispatch) $dp $dt))))

(DEF ev_dispatch_fn
  (, (DEF ev_walk_step_fn $wp $wt))
  (O (+ (exec (warmr 163 ev_record_var)
          (, (ev_is_var $id $path $node 1)
             (ev_is_exp $id $path $node $ie))
          (O (+ (extracted_var_path $id $path $node))
             (- (ev_is_var $id $path $node 1))
             (- (ev_is_exp $id $path $node $ie)))))
     (+ (exec (warmr 163 ev_discard_atom)
          (, (ev_is_var $id $path $node 0)
             (ev_is_exp $id $path $node 0))
          (O (- (ev_is_var $id $path $node 0))
             (- (ev_is_exp $id $path $node 0)))))
     (+ (exec (warmr 163 ev_split_arity1)
          (, (ev_is_var $id $path ($f $a0) 0)
             (ev_is_exp $id $path ($f $a0) 1))
          (O (+ (ev_walk $id ($path 0) $f))
             (+ (ev_walk $id ($path 1) $a0))
             (- (ev_is_var $id $path ($f $a0) 0))
             (- (ev_is_exp $id $path ($f $a0) 1))
             (+ (exec (warmr 162 ev_check_var_exp) $wp $wt)))))
     (+ (exec (warmr 163 ev_split_arity2)
          (, (ev_is_var $id $path ($f $a0 $a1) 0)
             (ev_is_exp $id $path ($f $a0 $a1) 1))
          (O (+ (ev_walk $id ($path 0) $f))
             (+ (ev_walk $id ($path 1) $a0))
             (+ (ev_walk $id ($path 2) $a1))
             (- (ev_is_var $id $path ($f $a0 $a1) 0))
             (- (ev_is_exp $id $path ($f $a0 $a1) 1))
             (+ (exec (warmr 162 ev_check_var_exp) $wp $wt)))))
     (+ (exec (warmr 163 ev_split_arity3)
          (, (ev_is_var $id $path ($f $a0 $a1 $a2) 0)
             (ev_is_exp $id $path ($f $a0 $a1 $a2) 1))
          (O (+ (ev_walk $id ($path 0) $f))
             (+ (ev_walk $id ($path 1) $a0))
             (+ (ev_walk $id ($path 2) $a1))
             (+ (ev_walk $id ($path 3) $a2))
             (- (ev_is_var $id $path ($f $a0 $a1 $a2) 0))
             (- (ev_is_exp $id $path ($f $a0 $a1 $a2) 1))
             (+ (exec (warmr 162 ev_check_var_exp) $wp $wt)))))
     (+ (exec (warmr 163 ev_split_arity4)
          (, (ev_is_var $id $path ($f $a0 $a1 $a2 $a3) 0)
             (ev_is_exp $id $path ($f $a0 $a1 $a2 $a3) 1))
          (O (+ (ev_walk $id ($path 0) $f))
             (+ (ev_walk $id ($path 1) $a0))
             (+ (ev_walk $id ($path 2) $a1))
             (+ (ev_walk $id ($path 3) $a2))
             (+ (ev_walk $id ($path 4) $a3))
             (- (ev_is_var $id $path ($f $a0 $a1 $a2 $a3) 0))
             (- (ev_is_exp $id $path ($f $a0 $a1 $a2 $a3) 1))
             (+ (exec (warmr 162 ev_check_var_exp) $wp $wt)))))))

;; -----------------------------------------------------------------------------
;; 2. Shallow Abstraction (1-level deep abstraction of nested expressions)
;; -----------------------------------------------------------------------------
;; Runs at warmr 179..181 so valuation (170..178) feeds it before specialization (190+).

(exec (warmr 179 sa_classify)
  (, (shallow_abstract_req $id $path (var $idx) $val))
  (O (pure (sa_is_var $id $path (var $idx) $val $iv) $iv (i8_to_string (is_var (' $val))))
     (pure (sa_is_exp $id $path (var $idx) $val $ie) $ie (i8_to_string (is_exp (' $val))))
     (- (shallow_abstract_req $id $path (var $idx) $val))))

(exec (warmr 181 sa_keep_var)
  (, (sa_is_var $id $path (var $idx) $val 1)
     (sa_is_exp $id $path (var $idx) $val $ie))
  (O (+ (shallow_abstraction_binding $id $path (var $idx) $val))
     (- (sa_is_var $id $path (var $idx) $val 1))
     (- (sa_is_exp $id $path (var $idx) $val $ie))))

(exec (warmr 181 sa_keep_atom)
  (, (sa_is_var $id $path (var $idx) $val 0)
     (sa_is_exp $id $path (var $idx) $val 0))
  (O (+ (shallow_abstraction_binding $id $path (var $idx) $val))
     (- (sa_is_var $id $path (var $idx) $val 0))
     (- (sa_is_exp $id $path (var $idx) $val 0))))

(exec (warmr 181 sa_abstract_expr1)
  (, (sa_is_var $id $path (var $idx) ($link $a1) 0)
     (sa_is_exp $id $path (var $idx) ($link $a1) 1))
  (O (+ (shallow_abstraction_binding $id $path (var $idx) ($link (var ($idx 1)))))
     (- (sa_is_var $id $path (var $idx) ($link $a1) 0))
     (- (sa_is_exp $id $path (var $idx) ($link $a1) 1))))

(exec (warmr 181 sa_abstract_expr2)
  (, (sa_is_var $id $path (var $idx) ($link $a1 $a2) 0)
     (sa_is_exp $id $path (var $idx) ($link $a1 $a2) 1))
  (O (+ (shallow_abstraction_binding $id $path (var $idx) ($link (var ($idx 1)) (var ($idx 2)))))
     (- (sa_is_var $id $path (var $idx) ($link $a1 $a2) 0))
     (- (sa_is_exp $id $path (var $idx) ($link $a1 $a2) 1))))

(exec (warmr 181 sa_abstract_expr3)
  (, (sa_is_var $id $path (var $idx) ($link $a1 $a2 $a3) 0)
     (sa_is_exp $id $path (var $idx) ($link $a1 $a2 $a3) 1))
  (O (+ (shallow_abstraction_binding $id $path (var $idx) ($link (var ($idx 1)) (var ($idx 2)) (var ($idx 3)))))
     (- (sa_is_var $id $path (var $idx) ($link $a1 $a2 $a3) 0))
     (- (sa_is_exp $id $path (var $idx) ($link $a1 $a2 $a3) 1))))

(exec (warmr 181 sa_abstract_expr4)
  (, (sa_is_var $id $path (var $idx) ($link $a1 $a2 $a3 $a4) 0)
     (sa_is_exp $id $path (var $idx) ($link $a1 $a2 $a3 $a4) 1))
  (O (+ (shallow_abstraction_binding $id $path (var $idx) ($link (var ($idx 1)) (var ($idx 2)) (var ($idx 3)) (var ($idx 4)))))
     (- (sa_is_var $id $path (var $idx) ($link $a1 $a2 $a3 $a4) 0))
     (- (sa_is_exp $id $path (var $idx) ($link $a1 $a2 $a3 $a4) 1))))
