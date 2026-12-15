;; =============================================================================
;; src/abstraction/valuation.metta
;; =============================================================================
;; Purpose:
;;   Database valuation over relational facts (FACT <expr> or raw facts) for
;;   extracting variable bindings and shallow-abstractable domain values.
;;
;; Request:
;;   (valuation_req <id> <template_pattern>)
;;     where <template_pattern> is e.g. (Inheritance $x $y) or (Parent (var 0) (var 1)).
;;
;; Outputs:
;;   - (valuation_match <id> <matched_fact>)
;;   - (valuation_binding <id> <slot_index> <var_marker> <concrete_value>)
;;   - (valuation_binding <id> <slot_index> <var_marker> <var_marker>)
;;   - And feeds (shallow_abstract_req <id> <slot_index> <var_marker> <val>)
;;     when (AUTO_SHALLOW_ABSTRACT TRUE) is present.
;;
;; Priority Convention (warmr 170..179):
;;   Runs after abstraction variable extraction (160..169) and before
;;   specialization (190..229).
;; =============================================================================

;; Normalize template to indexed form and spawn matcher over raw facts or FACT wrappers
(exec (warmr 170 val_init)
  (, (valuation_req $id $template))
  (O (pure (val_indexed_tpl $id $idx) $idx (vars_to_indices (' $template)))
     (- (valuation_req $id $template))))

;; Spawn dynamic matcher for raw facts matching $template
(exec (warmr 171 val_spawn_matcher)
  (, (val_indexed_tpl $id $idx))
  (O (pure $exec_raw $exec_raw
       (indices_to_vars (' (exec (warmr 172 val_match_raw) (, $idx) (O (+ (valuation_match $id $idx)))))))
     (pure $exec_fact $exec_fact
       (indices_to_vars (' (exec (warmr 172 val_match_fact) (, (FACT $idx)) (O (+ (valuation_match $id $idx)))))))))

;; Extract slot bindings for arity 1..4 templates
(exec (warmr 174 val_bind_arity1)
  (, (val_indexed_tpl $id ($p $t0))
     (valuation_match $id ($p $v0)))
  (O (+ (val_slot_cand $id 1 $t0 $v0))))

(exec (warmr 174 val_bind_arity2)
  (, (val_indexed_tpl $id ($p $t0 $t1))
     (valuation_match $id ($p $v0 $v1)))
  (O (+ (val_slot_cand $id 1 $t0 $v0))
     (+ (val_slot_cand $id 2 $t1 $v1))))

(exec (warmr 174 val_bind_arity3)
  (, (val_indexed_tpl $id ($p $t0 $t1 $t2))
     (valuation_match $id ($p $v0 $v1 $v2)))
  (O (+ (val_slot_cand $id 1 $t0 $v0))
     (+ (val_slot_cand $id 2 $t1 $v1))
     (+ (val_slot_cand $id 3 $t2 $v2))))

(exec (warmr 174 val_bind_arity4)
  (, (val_indexed_tpl $id ($p $t0 $t1 $t2 $t3))
     (valuation_match $id ($p $v0 $v1 $v2 $v3)))
  (O (+ (val_slot_cand $id 1 $t0 $v0))
     (+ (val_slot_cand $id 2 $t1 $v1))
     (+ (val_slot_cand $id 3 $t2 $v2))
     (+ (val_slot_cand $id 4 $t3 $v3))))

;; Keep only bindings where the template slot is a (var ...) marker
(exec (warmr 176 val_emit_var_binding)
  (, (val_slot_cand $id $slot (var $vi) $val))
  (O (+ (valuation_binding $id $slot (var $vi) $val))
     (+ (valuation_binding $id $slot (var $vi) (var $vi)))
     (- (val_slot_cand $id $slot (var $vi) $val))))

(exec (warmr 177 val_drop_nonvar_slot)
  (, (val_slot_cand $id $slot $nonvar $val))
  (O (- (val_slot_cand $id $slot $nonvar $val))))

;; Optional bridge to shallow abstraction
(exec (warmr 178 val_to_shallow_abstract)
  (, (AUTO_SHALLOW_ABSTRACT TRUE)
     (valuation_binding $id $slot (var $vi) $val))
  (O (+ (shallow_abstract_req $id $slot (var $vi) $val))))
