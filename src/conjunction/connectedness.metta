;; =============================================================================
;; src/conjunction/connectedness.metta
;; =============================================================================
;; Purpose:
;;   Shared-variable detection and connected conjunction variant generation
;;   for WARMR's conjunction expansion (arities 1..4).
;;   Every per-cycle rule is defined via DEF and scheduled dynamically by
;;   conj_expand_step_fn so expansion works at arbitrary depth 1, 2, 3, 4+.
;;
;; Priority Namespace: conj c200..c290
;; =============================================================================

;; -----------------------------------------------------------------------------
;; 1. Variable Extraction & Choice Generation (c200..c208)
;; -----------------------------------------------------------------------------
(DEF conn_prepare_vars_fn
  (, (conj_expand_todo $old_size $conjunct $key_var)
     (DEF conn_compute_fresh_fn $fp $ft))
  (O (pure (conn_vars_list $old_size $conjunct $vars) $vars
       (indexed_vars_in_expr (' $conjunct)))
     (+ (exec (warmr_conj c202 conn_compute_fresh) $fp $ft))))

(DEF conn_compute_fresh_fn
  (, (conj_expand_todo $old_size $conjunct $key_var)
     (conn_vars_list $old_size $conjunct $vars)
     (DEF conn_unroll_existing_fn $up $ut))
  (O (pure (conn_fresh_idx $old_size $conjunct $k) $k (size-atom (' $vars)))
     (+ (conn_vars_walk $old_size $conjunct $vars))
     (- (conn_vars_list $old_size $conjunct $vars))
     (+ (exec (warmr_conj c204 conn_emit_fresh)
          (, (conn_fresh_idx $os $c $fk))
          (O (+ (conn_var_choice $os $c (var $fk) fresh))
             (- (conn_fresh_idx $os $c $fk)))))
     (+ (exec (warmr_conj c205 conn_unroll_existing) $up $ut))))

(DEF conn_unroll_existing_fn
  (, (conn_vars_walk $old_size $conjunct $rem)
     (DEF conn_unroll_existing_fn $up $ut))
  (O (pure (conn_var_head $old_size $conjunct $v) $v (car-atom (' $rem)))
     (pure (conn_vars_walk $old_size $conjunct $rest) $rest (cdr-atom (' $rem)))
     (- (conn_vars_walk $old_size $conjunct $rem))
     (+ (exec (warmr_conj c206 conn_save_existing)
          (, (conn_var_head $os $c $hv))
          (O (+ (conn_var_choice $os $c $hv existing))
             (- (conn_var_head $os $c $hv)))))
     (+ (exec (warmr_conj c205 conn_unroll_existing) $up $ut))))

;; -----------------------------------------------------------------------------
;; 2. Pair Conjunctions with Bases & Classify Shapes (c210..c226)
;; -----------------------------------------------------------------------------
(DEF conn_schedule_variants_fn
  (, (conj_expand_todo $old_size $conjunct $key_var)
     (DEF conn_classify_shapes_fn $csp $cst)
     (DEF conn_emit_a12_fn $e12p $e12t)
     (DEF conn_emit_a34_fn $e34p $e34t))
  (O (+ (exec (warmr_conj c212 conn_pair_base)
          (, (conj_expand_todo $os $c $kv)
             (conj_base $base))
          (O (+ (conn_pair_todo $os $c $base)))))
     (+ (exec (warmr_conj c220 conn_classify_shapes) $csp $cst))
     (+ (exec (warmr_conj c230 conn_emit_a12) $e12p $e12t))
     (+ (exec (warmr_conj c231 conn_emit_a34) $e34p $e34t))))

(DEF conn_classify_shapes_fn
  (, (conj_expand_todo $old_size $conjunct $key_var))
  (O (+ (exec (warmr_conj c221 conn_classify_a1)
          (, (conn_pair_todo $os $c ($p $a0)))
          (O (pure (conn_a1_v0 $os $c ($p $a0) $iv0) $iv0 (i8_to_string (is_var (' $a0))))
             (- (conn_pair_todo $os $c ($p $a0))))))
     (+ (exec (warmr_conj c221 conn_classify_a2)
          (, (conn_pair_todo $os $c ($p $a0 $a1)))
          (O (pure (conn_a2_v0 $os $c ($p $a0 $a1) $iv0) $iv0 (i8_to_string (is_var (' $a0))))
             (pure (conn_a2_v1 $os $c ($p $a0 $a1) $iv1) $iv1 (i8_to_string (is_var (' $a1))))
             (- (conn_pair_todo $os $c ($p $a0 $a1))))))
     (+ (exec (warmr_conj c225 conn_a2_check_same)
          (, (conn_a2_v0 $os $c ($p (var $i0) (var $i1)) 1)
             (conn_a2_v1 $os $c ($p (var $i0) (var $i1)) 1))
          (O (pure (conn_a2_same $os $c ($p (var $i0) (var $i1)) $same) $same
               (eq_i32 (i32_from_string $i0) (i32_from_string $i1))))))
     (+ (exec (warmr_conj c221 conn_classify_a3)
          (, (conn_pair_todo $os $c ($p $a0 $a1 $a2)))
          (O (pure (conn_a3_v0 $os $c ($p $a0 $a1 $a2) $iv0) $iv0 (i8_to_string (is_var (' $a0))))
             (pure (conn_a3_v1 $os $c ($p $a0 $a1 $a2) $iv1) $iv1 (i8_to_string (is_var (' $a1))))
             (pure (conn_a3_v2 $os $c ($p $a0 $a1 $a2) $iv2) $iv2 (i8_to_string (is_var (' $a2))))
             (- (conn_pair_todo $os $c ($p $a0 $a1 $a2))))))
     (+ (exec (warmr_conj c221 conn_classify_a4)
          (, (conn_pair_todo $os $c ($p $a0 $a1 $a2 $a3)))
          (O (pure (conn_a4_v0 $os $c ($p $a0 $a1 $a2 $a3) $iv0) $iv0 (i8_to_string (is_var (' $a0))))
             (pure (conn_a4_v1 $os $c ($p $a0 $a1 $a2 $a3) $iv1) $iv1 (i8_to_string (is_var (' $a1))))
             (- (conn_pair_todo $os $c ($p $a0 $a1 $a2 $a3))))))))

;; -----------------------------------------------------------------------------
;; 3. Emit Connected Variants for Arities 1 & 2 (c230)
;; -----------------------------------------------------------------------------
(DEF conn_emit_a12_fn
  (, (conj_expand_todo $old_size $conjunct $key_var))
  (O (+ (exec (warmr_conj c232 conn_emit_a1_var)
          (, (conn_a1_v0 $os $c ($p $a0) 1)
             (conn_var_choice $os $c $out existing))
          (O (+ (conj_connected_base $os $c ($p $out))))))
     (+ (exec (warmr_conj c232 conn_emit_a2_same)
          (, (conn_a2_same $os $c ($p $s0 $s1) true)
             (conn_var_choice $os $c $out existing))
          (O (+ (conj_connected_base $os $c ($p $out $out))))))
     (+ (exec (warmr_conj c232 conn_emit_a2_left_exist)
          (, (conn_a2_same $os $c ($p $s0 $s1) false)
             (conn_var_choice $os $c $lout existing)
             (conn_var_choice $os $c $rout $rkind))
          (O (+ (conj_connected_base $os $c ($p $lout $rout))))))
     (+ (exec (warmr_conj c232 conn_emit_a2_right_exist)
          (, (conn_a2_same $os $c ($p $s0 $s1) false)
             (conn_var_choice $os $c $lout fresh)
             (conn_var_choice $os $c $rout existing))
          (O (+ (conj_connected_base $os $c ($p $lout $rout))))))
     (+ (exec (warmr_conj c232 conn_emit_a2_vc)
          (, (conn_a2_v0 $os $c ($p $a0 $c1) 1)
             (conn_a2_v1 $os $c ($p $a0 $c1) 0)
             (conn_var_choice $os $c $out existing))
          (O (+ (conj_connected_base $os $c ($p $out $c1))))))
     (+ (exec (warmr_conj c232 conn_emit_a2_cv)
          (, (conn_a2_v0 $os $c ($p $c0 $a1) 0)
             (conn_a2_v1 $os $c ($p $c0 $a1) 1)
             (conn_var_choice $os $c $out existing))
          (O (+ (conj_connected_base $os $c ($p $c0 $out))))))))

;; -----------------------------------------------------------------------------
;; 4. Emit Connected Variants for Arities 3 & 4 (c231)
;; -----------------------------------------------------------------------------
(DEF conn_emit_a34_fn
  (, (conj_expand_todo $old_size $conjunct $key_var))
  (O (+ (exec (warmr_conj c233 conn_emit_a3_vvc_e)
          (, (conn_a3_v0 $os $c ($p $a0 $a1 $c2) 1)
             (conn_a3_v1 $os $c ($p $a0 $a1 $c2) 1)
             (conn_a3_v2 $os $c ($p $a0 $a1 $c2) 0)
             (conn_var_choice $os $c $v0 existing)
             (conn_var_choice $os $c $v1 $k1))
          (O (+ (conj_connected_base $os $c ($p $v0 $v1 $c2))))))
     (+ (exec (warmr_conj c233 conn_emit_a3_vvc_f)
          (, (conn_a3_v0 $os $c ($p $a0 $a1 $c2) 1)
             (conn_a3_v1 $os $c ($p $a0 $a1 $c2) 1)
             (conn_a3_v2 $os $c ($p $a0 $a1 $c2) 0)
             (conn_var_choice $os $c $v0 fresh)
             (conn_var_choice $os $c $v1 existing))
          (O (+ (conj_connected_base $os $c ($p $v0 $v1 $c2))))))
     (+ (exec (warmr_conj c233 conn_emit_a3_vcc)
          (, (conn_a3_v0 $os $c ($p $a0 $c1 $c2) 1)
             (conn_a3_v1 $os $c ($p $a0 $c1 $c2) 0)
             (conn_a3_v2 $os $c ($p $a0 $c1 $c2) 0)
             (conn_var_choice $os $c $v0 existing))
          (O (+ (conj_connected_base $os $c ($p $v0 $c1 $c2))))))
     (+ (exec (warmr_conj c233 conn_emit_a4_vccc)
          (, (conn_a4_v0 $os $c ($p $a0 $c1 $c2 $c3) 1)
             (conn_a4_v1 $os $c ($p $a0 $c1 $c2 $c3) 0)
             (conn_var_choice $os $c $v0 existing))
          (O (+ (conj_connected_base $os $c ($p $v0 $c1 $c2 $c3))))))
     (+ (exec (warmr_conj c233 conn_emit_a4_vvcc)
          (, (conn_a4_v0 $os $c ($p $a0 $a1 $c2 $c3) 1)
             (conn_a4_v1 $os $c ($p $a0 $a1 $c2 $c3) 1)
             (conn_var_choice $os $c $v0 existing)
             (conn_var_choice $os $c $v1 $k1))
          (O (+ (conj_connected_base $os $c ($p $v0 $v1 $c2 $c3))))))))

;; -----------------------------------------------------------------------------
;; 5. Cleanup Temporary Connectedness State (c290)
;; -----------------------------------------------------------------------------
(DEF conn_cleanup_fn
  (, (conj_expand_todo $old_size $conjunct $key_var))
  (O (+ (exec (warmr_conj c290 conn_clean_choices)
          (, (conn_var_choice $os $c $v $k))
          (O (- (conn_var_choice $os $c $v $k)))))
     (+ (exec (warmr_conj c290 conn_clean_a1)
          (, (conn_a1_v0 $os $c $b $iv0))
          (O (- (conn_a1_v0 $os $c $b $iv0)))))
     (+ (exec (warmr_conj c290 conn_clean_a2_0)
          (, (conn_a2_v0 $os $c $b $iv0))
          (O (- (conn_a2_v0 $os $c $b $iv0)))))
     (+ (exec (warmr_conj c290 conn_clean_a2_1)
          (, (conn_a2_v1 $os $c $b $iv1))
          (O (- (conn_a2_v1 $os $c $b $iv1)))))
     (+ (exec (warmr_conj c290 conn_clean_a2_s)
          (, (conn_a2_same $os $c $b $sm))
          (O (- (conn_a2_same $os $c $b $sm)))))
     (+ (exec (warmr_conj c290 conn_clean_a3_0)
          (, (conn_a3_v0 $os $c $b $iv0))
          (O (- (conn_a3_v0 $os $c $b $iv0)))))
     (+ (exec (warmr_conj c290 conn_clean_a3_1)
          (, (conn_a3_v1 $os $c $b $iv1))
          (O (- (conn_a3_v1 $os $c $b $iv1)))))
     (+ (exec (warmr_conj c290 conn_clean_a3_2)
          (, (conn_a3_v2 $os $c $b $iv2))
          (O (- (conn_a3_v2 $os $c $b $iv2)))))
     (+ (exec (warmr_conj c290 conn_clean_a4_0)
          (, (conn_a4_v0 $os $c $b $iv0))
          (O (- (conn_a4_v0 $os $c $b $iv0)))))
     (+ (exec (warmr_conj c290 conn_clean_a4_1)
          (, (conn_a4_v1 $os $c $b $iv1))
          (O (- (conn_a4_v1 $os $c $b $iv1)))))))
