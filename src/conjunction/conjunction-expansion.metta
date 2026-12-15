;; =============================================================================
;; src/conjunction/conjunction-expansion.metta
;; =============================================================================
;; Purpose:
;;   Connected Conjunction Expansion Engine for WARMR.
;;   Adopts Pattern-miner-mm2's iterative connected conjunction expansion while
;;   supporting multi-arity relations (1..4), key-variable preservation, optional
;;   WRMODE bias gating, and both complete-match and key-projected support modes.
;;
;; Inputs:
;;   (INPUT MIN_SUPPORT <n>)
;;   (INPUT MAX_LENGTH <m>)
;;   (CONJ_SUPPORT_MODE complete_match | key_projected)
;;   (CONJ_KEY_PRED <pred>)                  ;; needed for key_projected
;;   (CONJ_USE_BIAS TRUE | FALSE)            ;; optional WRMODE seed generation
;;   (conj_seed <raw_pattern>)               ;; e.g. (conj_seed (Parent $x $y))
;;
;; Outputs:
;;   (conj_frequent_pattern <size> <canon_conjunct> <support>)   [levels 1..m]
;;   (conj_expanded_final <size> <canon_conjunct> <support>)     [level == m]
;;
;; Priority Namespace: conj c005..c900
;; =============================================================================

;; -----------------------------------------------------------------------------
;; 1. Optional WRMODE Bias Seed Generator (c005)
;; -----------------------------------------------------------------------------
(exec (warmr_conj c005 conj_bias_seed_a1)
  (, (CONJ_USE_BIAS TRUE)
     (allowed_body_predicate $kp $pred ((+ $t0))))
  (O (+ (conj_seed ($pred (var 0))))))

(exec (warmr_conj c005 conj_bias_seed_a2_vc)
  (, (CONJ_USE_BIAS TRUE)
     (allowed_body_predicate $kp $pred ((+ $t0) (# $t1)))
     (valid_constant $t1 $c1))
  (O (+ (conj_seed ($pred (var 0) $c1)))))

(exec (warmr_conj c005 conj_bias_seed_a2_cv)
  (, (CONJ_USE_BIAS TRUE)
     (allowed_body_predicate $kp $pred ((# $t0) (+ $t1)))
     (valid_constant $t0 $c0))
  (O (+ (conj_seed ($pred $c0 (var 0))))))

(exec (warmr_conj c005 conj_bias_seed_a2_vv)
  (, (CONJ_USE_BIAS TRUE)
     (allowed_body_predicate $kp $pred ((+ $t0) (- $t1))))
  (O (+ (conj_seed ($pred (var 0) (var 1))))))

(exec (warmr_conj c005 conj_bias_seed_a2_pm)
  (, (CONJ_USE_BIAS TRUE)
     (allowed_body_predicate $kp $pred ((± $t0) (± $t1))))
  (O (+ (conj_seed ($pred (var 0) (var 1))))
     (+ (conj_seed ($pred (var 0) (var 0))))))

(exec (warmr_conj c005 conj_bias_seed_a3_vvc)
  (, (CONJ_USE_BIAS TRUE)
     (allowed_body_predicate $kp $pred ((+ $t0) (- $t1) (# $t2)))
     (valid_constant $t2 $c2))
  (O (+ (conj_seed ($pred (var 0) (var 1) $c2)))))

(exec (warmr_conj c005 conj_bias_seed_a4_vccc)
  (, (CONJ_USE_BIAS TRUE)
     (allowed_body_predicate $kp $pred ((+ $t0) (# $t1) (# $t2) (# $t3)))
     (valid_constant $t1 $c1)
     (valid_constant $t2 $c2)
     (valid_constant $t3 $c3))
  (O (+ (conj_seed ($pred (var 0) $c1 $c2 $c3)))))

;; -----------------------------------------------------------------------------
;; 2. Normalize Seeds & Kick Off Support Cycle (c010..c020)
;; -----------------------------------------------------------------------------
(exec (warmr_conj c010 conj_normalize_seeds)
  (, (conj_seed $pat))
  (O (pure (conj_base $base) $base (vars_to_indices (' $pat)))
     (- (conj_seed $pat))))

(exec (warmr_conj c012 conj_queue_seed)
  (, (conj_base $base))
  (O (+ (conj_pending 1 ($base) (var 0)))))

(exec (warmr_conj c020 conj_bootstrap_cycle)
  (, (DEF conj_cycle_fn $cp $ct))
  (O (+ (exec (warmr_conj c100 conj_cycle) $cp $ct))))

;; -----------------------------------------------------------------------------
;; 3. Recursive Level-Wise Expansion Cycle (c100..c390)
;; -----------------------------------------------------------------------------
(DEF conj_cycle_fn
  (, (conj_pending $size $conjunct $key_var)
     (DEF conj_cache_hit_fn $chp $cht)
     (DEF conj_cache_miss_fn $cmp $cmt)
     (DEF conj_eval_dispatch_fn $edp $edt)
     (DEF conj_cache_store_fn $csp $cst)
     (DEF conj_filter_fn $fp $ft)
     (DEF conj_depth_gate_fn $dp $dt)
     (DEF conj_expand_step_fn $ep $et))
  (O (- (conj_pending $size $conjunct $key_var))
     (+ (conj_eval_req $size $conjunct $key_var))
     (+ (exec (warmr_conj c106 conj_cache_hit) $chp $cht))
     (+ (exec (warmr_conj c107 conj_cache_miss) $cmp $cmt))
     (+ (exec (warmr_conj c108 conj_eval_dispatch) $edp $edt))
     (+ (exec (warmr_conj c127 conj_cache_store) $csp $cst))
     (+ (exec (warmr_conj c130 conj_filter) $fp $ft))
     (+ (exec (warmr_conj c150 conj_depth_gate) $dp $dt))
     (+ (exec (warmr_conj c208 conj_expand_step) $ep $et))))

(DEF conj_eval_dispatch_fn
  (, (conj_eval_req $size $conjunct $key_var)
     (DEF conj_eval_complete_fn $ecp $ect)
     (DEF conj_eval_key_fn $ekp $ekt)
     (DEF conj_eval_key_count_fn $ekcp $ekct)
     (DEF conj_eval_key_zero_fn $ekzp $ekzt)
     (DEF conj_eval_key_clean_fn $ekclp $ekclt)
     (DEF conj_eval_key_clean_req_fn $ekcrp $ekcrt))
  (O (+ (exec (warmr_conj c110 conj_eval_c) $ecp $ect))
     (+ (exec (warmr_conj c110 conj_eval_k) $ekp $ekt))
     (+ (exec (warmr_conj c125 conj_eval_k_count) $ekcp $ekct))
     (+ (exec (warmr_conj c126 conj_eval_k_zero) $ekzp $ekzt))
     (+ (exec (warmr_conj c128 conj_eval_k_clean) $ekclp $ekclt))
     (+ (exec (warmr_conj c129 conj_eval_k_clean_req) $ekcrp $ekcrt))))

;; Filter by MIN_SUPPORT
(DEF conj_filter_fn
  (, (conj_support_result $size $conjunct $key_var $sup)
     (INPUT MIN_SUPPORT $min_s)
     (DEF conj_classify_fn $cp $ct))
  (O (pure (conj_passes_min $size $conjunct $key_var $sup $ok) $ok
       (ge_i64 (i64_from_string $sup) (i64_from_string $min_s)))
     (- (conj_support_result $size $conjunct $key_var $sup))
     (+ (exec (warmr_conj c135 conj_classify) $cp $ct))))

(DEF conj_classify_fn
  (, (conj_passes_min $size $conjunct $key_var $sup $ok))
  (O (+ (exec (warmr_conj c136 conj_save_freq)
          (, (conj_passes_min $s $c $kv $sp true))
          (O (+ (conj_frequent_pattern $s $c $sp))
             (+ (conj_freq_ready $s $c $kv $sp))
             (- (conj_passes_min $s $c $kv $sp true)))))
     (+ (exec (warmr_conj c136 conj_drop_infreq)
          (, (conj_passes_min $s $c $kv $sp false))
          (O (- (conj_passes_min $s $c $kv $sp false)))))))

;; Emit conj_expanded_final at MAX_LENGTH, else gate expansion if size < MAX_LENGTH
(DEF conj_depth_gate_fn
  (, (conj_freq_ready $size $conjunct $key_var $sup)
     (INPUT MAX_LENGTH $max_l)
     (DEF conj_gate_branch_fn $gbp $gbt))
  (O (pure (conj_can_expand $size $conjunct $key_var $sup $can) $can
       (lt_i64 (i64_from_string $size) (i64_from_string $max_l)))
     (- (conj_freq_ready $size $conjunct $key_var $sup))
     (+ (exec (warmr_conj c155 conj_gate_branch) $gbp $gbt))))

(DEF conj_gate_branch_fn
  (, (conj_can_expand $size $conjunct $key_var $sup $can))
  (O (+ (exec (warmr_conj c156 conj_queue_expand)
          (, (conj_can_expand $s $c $kv $sp true))
          (O (+ (conj_expand_todo $s $c $kv))
             (- (conj_can_expand $s $c $kv $sp true)))))
     (+ (exec (warmr_conj c156 conj_stop_expand)
          (, (conj_can_expand $s $c $kv $sp false))
          (O (+ (conj_expanded_final $s $c $sp))
             (- (conj_can_expand $s $c $kv $sp false)))))))

;; Schedule variable extraction, variant generation, union, canonicalization, and next cycle
(DEF conj_expand_step_fn
  (, (conj_expand_todo $old_size $conjunct $key_var)
     (DEF conn_prepare_vars_fn $pvp $pvt)
     (DEF conn_schedule_variants_fn $svp $svt)
     (DEF conn_cleanup_fn $cp $ct)
     (DEF conj_build_union_fn $up $ut)
     (DEF conj_canon_sort_fn $canp $cant))
  (O (+ (exec (warmr_conj c200 conn_prepare_vars) $pvp $pvt))
     (+ (exec (warmr_conj c210 conn_schedule_variants) $svp $svt))
     (+ (exec (warmr_conj c285 conn_cleanup_todo) $cp $ct))
     (+ (exec (warmr_conj c300 conj_build_union) $up $ut))
     (+ (exec (warmr_conj c310 conj_canon_sort) $canp $cant))
     (+ (exec (warmr_conj c305 conj_drop_todo)
          (, (conj_expand_todo $os $c $kv))
          (O (- (conj_expand_todo $os $c $kv)))))))

;; Union connected base with current conjunct
(DEF conj_build_union_fn
  (, (conj_expand_todo $old_size $conjunct $key_var)
     (conj_connected_base $old_size $conjunct $base))
  (O (pure (conj_raw_cand $old_size $key_var $raw) $raw
       (union-atom (' (($base) $conjunct))))
     (- (conj_connected_base $old_size $conjunct $base))))

;; -----------------------------------------------------------------------------
;; 4. Canonicalization with Key-Variable Tracking & Growth/Redundancy Checks
;; -----------------------------------------------------------------------------
(DEF conj_canon_sort_fn
  (, (conj_raw_cand $old_size $key_var $raw)
     (DEF conj_canon_uniq_fn $up $ut))
  (O (pure (conj_sorted $old_size $key_var $sorted) $sorted (sort-atom (' $raw)))
     (- (conj_raw_cand $old_size $key_var $raw))
     (+ (exec (warmr_conj c315 conj_canon_uniq) $up $ut))))

(DEF conj_canon_uniq_fn
  (, (conj_sorted $old_size $key_var $sorted)
     (DEF conj_canon_pack_fn $pp $pt))
  (O (pure (conj_uniq $old_size $key_var $uniq) $uniq (unique-atom (' $sorted)))
     (- (conj_sorted $old_size $key_var $sorted))
     (+ (exec (warmr_conj c320 conj_canon_pack) $pp $pt))))

(DEF conj_canon_pack_fn
  (, (conj_uniq $old_size $key_var $uniq)
     (DEF conj_canon_vars_fn $vp $vt))
  (O (pure (conj_packed $old_size $packed) $packed
       (append (' (($uniq) ($key_var)))))
     (- (conj_uniq $old_size $key_var $uniq))
     (+ (exec (warmr_conj c325 conj_canon_vars) $vp $vt))))

(DEF conj_canon_vars_fn
  (, (conj_packed $old_size $packed)
     (DEF conj_canon_idx_fn $ip $it))
  (O (pure (conj_as_vars $old_size $as_vars) $as_vars
       (indices_to_vars (' $packed)))
     (- (conj_packed $old_size $packed))
     (+ (exec (warmr_conj c330 conj_canon_idx) $ip $it))))

(DEF conj_canon_idx_fn
  (, (conj_as_vars $old_size $as_vars)
     (DEF conj_canon_unpack_fn $up $ut))
  (O (pure (conj_norm_pair $old_size $norm_pair) $norm_pair
       (vars_to_indices (' $as_vars)))
     (- (conj_as_vars $old_size $as_vars))
     (+ (exec (warmr_conj c335 conj_canon_unpack) $up $ut))))

(DEF conj_canon_unpack_fn
  (, (conj_norm_pair $old_size ($canon_body $new_key_var))
     (DEF conj_abstract_check_fn $ap $at)
     (DEF conj_growth_check_fn $gp $gt))
  (O (pure (conj_cand_ready $old_size $canon_body $new_key_var $new_size) $new_size
       (size-atom (' $canon_body)))
     (- (conj_norm_pair $old_size ($canon_body $new_key_var)))
     (+ (exec (warmr_conj c340 conj_abstract_check) $ap $at))
     (+ (exec (warmr_conj c350 conj_growth_check) $gp $gt))))

;; Check new_size > old_size and new_size <= MAX_LENGTH, then queue conj_pending & loop!
(DEF conj_growth_check_fn
  (, (conj_cand_ready $old_size $cand $key_var $new_size)
     (INPUT MAX_LENGTH $max_l)
     (DEF conj_queue_next_fn $qp $qt))
  (O (pure (conj_cand_ok $new_size $cand $key_var $ok) $ok
       (and_bool
         (le_i64 (i64_from_string $new_size) (i64_from_string $max_l))
         (gt_i64 (i64_from_string $new_size) (i64_from_string $old_size))))
     (- (conj_cand_ready $old_size $cand $key_var $new_size))
     (+ (exec (warmr_conj c355 conj_queue_next) $qp $qt))))

(DEF conj_queue_next_fn
  (, (conj_cand_ok $new_size $cand $key_var $ok)
     (DEF conj_cycle_fn $cp $ct))
  (O (+ (exec (warmr_conj c356 conj_accept_next)
          (, (conj_cand_ok $ns $c $kv true))
          (O (+ (conj_pending $ns $c $kv))
             (- (conj_cand_ok $ns $c $kv true))
             (+ (exec (warmr_conj c100 conj_cycle) $cp $ct)))))
     (+ (exec (warmr_conj c356 conj_reject_next)
          (, (conj_cand_ok $ns $c $kv false))
          (O (- (conj_cand_ok $ns $c $kv false)))))))

;; -----------------------------------------------------------------------------
;; 5. Final Cleanup of Remaining Bases (c900)
;; -----------------------------------------------------------------------------
(exec (warmr_conj c900 conj_cleanup_bases)
  (, (conj_base $b))
  (O (- (conj_base $b))))
