;; =============================================================================
;; src/conjunction/conjunction-support.metta
;; =============================================================================
;; Purpose:
;;   Support evaluation, abstract-clause redundancy filtering, and support-mode
;;   dispatch (complete_match vs. key_projected) for connected conjunction
;;   expansion.
;;
;; Configuration Inputs:
;;   (CONJ_SUPPORT_MODE complete_match | key_projected)   [default: complete_match]
;;   (CONJ_KEY_PRED <pred>)                               [default: positive_example]
;;   (CE_DROP_ABSTRACT TRUE | FALSE)                      [default: TRUE]
;;
;; Request:
;;   (conj_eval_req $size $conjunct $key_var)
;; Result:
;;   (conj_support_result $size $conjunct $key_var $support)
;;
;; Priority Namespace: conj c105..c129, c340..c355
;; =============================================================================

;; -----------------------------------------------------------------------------
;; 0. Run-Scoped Support Cache Setup, Gating, Store, & Counters (M4)
;; -----------------------------------------------------------------------------
;; Priorities: c003..c007, c102..c107, c127..c129, c950..c958
(exec (warmr_conj c003 conj_cache_init_scope)
  (, (SUPPORT_CACHE $flag))
  (O (+ (conj_active_cache_scope default))
     (+ (conj_hit_stats_pend))
     (+ (conj_miss_stats_pend))))

(exec (warmr_conj c004 conj_cache_override_scope)
  (, (CACHE_RUN_ID $id)
     (conj_active_cache_scope default))
  (O (- (conj_active_cache_scope default))
     (+ (conj_active_cache_scope $id))))

(exec (warmr_conj c006 conj_cache_invalidate)
  (, (SUPPORT_CACHE_INVALIDATE $scope)
     (support_cache $scope $mode $kv $canon $cnt))
  (O (- (support_cache $scope $mode $kv $canon $cnt))))

(exec (warmr_conj c007 conj_cache_clear_invalidate)
  (, (SUPPORT_CACHE_INVALIDATE $scope))
  (O (- (SUPPORT_CACHE_INVALIDATE $scope))))

(DEF conj_cache_hit_fn
  (, (SUPPORT_CACHE TRUE)
     (conj_active_cache_scope $scope)
     (CONJ_SUPPORT_MODE $mode)
     (conj_eval_req $size $conjunct $key_var)
     (support_cache $scope $mode $key_var $conjunct $cnt))
  (O (- (conj_eval_req $size $conjunct $key_var))
     (+ (conj_support_result $size $conjunct $key_var $cnt))
     (+ (conj_cache_hit_ev $scope (conj $size $conjunct $key_var)))))

(DEF conj_cache_miss_fn
  (, (SUPPORT_CACHE TRUE)
     (conj_active_cache_scope $scope)
     (CONJ_SUPPORT_MODE $mode)
     (conj_eval_req $size $conjunct $key_var))
  (O (+ (conj_cache_pending_store $scope $mode $size $conjunct $key_var))
     (+ (conj_cache_miss_ev $scope (conj $size $conjunct $key_var)))))

(DEF conj_cache_store_fn
  (, (conj_cache_pending_store $scope $mode $size $conjunct $key_var)
     (conj_support_result $size $conjunct $key_var $cnt))
  (O (+ (support_cache $scope $mode $key_var $conjunct $cnt))
     (- (conj_cache_pending_store $scope $mode $size $conjunct $key_var))))

;; Standalone id-tagged cacheable requests: (conj_cached_eval_req $req_id $size $conjunct $key_var)
(exec (warmr_conj c102 conj_cached_req_hit)
  (, (SUPPORT_CACHE TRUE)
     (conj_active_cache_scope $scope)
     (CONJ_SUPPORT_MODE $mode)
     (conj_cached_eval_req $req_id $size $conjunct $key_var)
     (support_cache $scope $mode $key_var $conjunct $cnt))
  (O (- (conj_cached_eval_req $req_id $size $conjunct $key_var))
     (+ (conj_cached_result $req_id $cnt))
     (+ (conj_cache_hit_ev $scope $req_id))))

(exec (warmr_conj c103 conj_cached_req_miss_cached)
  (, (SUPPORT_CACHE TRUE)
     (conj_active_cache_scope $scope)
     (CONJ_SUPPORT_MODE $mode)
     (conj_cached_eval_req $req_id $size $conjunct $key_var)
     (DEF conj_eval_complete_fn $ecp $ect)
     (DEF conj_eval_key_fn $ekp $ekt)
     (DEF conj_eval_key_count_fn $ekcp $ekct)
     (DEF conj_eval_key_zero_fn $ekzp $ekzt)
     (DEF conj_eval_key_clean_fn $ekclp $ekclt)
     (DEF conj_eval_key_clean_req_fn $ekcrp $ekcrt))
  (O (- (conj_cached_eval_req $req_id $size $conjunct $key_var))
     (+ (conj_eval_req $size $conjunct $key_var))
     (+ (conj_cached_wait $req_id $size $conjunct $key_var))
     (+ (conj_cache_pending_store $scope $mode $size $conjunct $key_var))
     (+ (conj_cache_miss_ev $scope $req_id))
     (+ (exec (warmr_conj c110 conj_eval_c) $ecp $ect))
     (+ (exec (warmr_conj c110 conj_eval_k) $ekp $ekt))
     (+ (exec (warmr_conj c125 conj_eval_k_count) $ekcp $ekct))
     (+ (exec (warmr_conj c126 conj_eval_k_zero) $ekzp $ekzt))
     (+ (exec (warmr_conj c128 conj_eval_k_clean) $ekclp $ekclt))
     (+ (exec (warmr_conj c129 conj_eval_k_clean_req) $ekcrp $ekcrt))))

(exec (warmr_conj c104 conj_cached_req_miss_uncached)
  (, (conj_cached_eval_req $req_id $size $conjunct $key_var)
     (DEF conj_eval_complete_fn $ecp $ect)
     (DEF conj_eval_key_fn $ekp $ekt)
     (DEF conj_eval_key_count_fn $ekcp $ekct)
     (DEF conj_eval_key_zero_fn $ekzp $ekzt)
     (DEF conj_eval_key_clean_fn $ekclp $ekclt)
     (DEF conj_eval_key_clean_req_fn $ekcrp $ekcrt))
  (O (- (conj_cached_eval_req $req_id $size $conjunct $key_var))
     (+ (conj_eval_req $size $conjunct $key_var))
     (+ (conj_cached_wait $req_id $size $conjunct $key_var))
     (+ (exec (warmr_conj c110 conj_eval_c) $ecp $ect))
     (+ (exec (warmr_conj c110 conj_eval_k) $ekp $ekt))
     (+ (exec (warmr_conj c125 conj_eval_k_count) $ekcp $ekct))
     (+ (exec (warmr_conj c126 conj_eval_k_zero) $ekzp $ekzt))
     (+ (exec (warmr_conj c128 conj_eval_k_clean) $ekclp $ekclt))
     (+ (exec (warmr_conj c129 conj_eval_k_clean_req) $ekcrp $ekcrt))))

(exec (warmr_conj c127 conj_standalone_cache_store)
  (, (conj_cache_pending_store $scope $mode $size $conjunct $key_var)
     (conj_support_result $size $conjunct $key_var $cnt))
  (O (+ (support_cache $scope $mode $key_var $conjunct $cnt))
     (- (conj_cache_pending_store $scope $mode $size $conjunct $key_var))))

(exec (warmr_conj c128 conj_resolve_cached_wait)
  (, (conj_cached_wait $req_id $size $conjunct $key_var)
     (conj_support_result $size $conjunct $key_var $cnt))
  (O (+ (conj_cached_result $req_id $cnt))
     (- (conj_cached_wait $req_id $size $conjunct $key_var))))

;; -----------------------------------------------------------------------------
;; 1. Optional 3-Clause Abstract Variable-Only Redundancy Check (MM2 parity)
;; -----------------------------------------------------------------------------
;; Rejects 3-clause candidates where ($p (var x) (var y)) is covered by both
;; ($p (var x) $other1) and ($p $other2 (var y)) with x != y.
;; Active when (CE_DROP_ABSTRACT TRUE) is present.

(DEF conj_abstract_check_fn
  (, (CE_DROP_ABSTRACT TRUE)
     (conj_cand_ready $old_size $cand $key_var 3))
  (O (+ (exec (warmr_conj c342 conj_abs_0lr)
          (, (conj_cand_ready $os (($p (var $x) (var $y)) ($p (var $x) $a) ($p $b (var $y))) $kv 3))
          (O (pure (conj_abs_reject $os (($p (var $x) (var $y)) ($p (var $x) $a) ($p $b (var $y))) $ne) $ne
               (ne_i32 (i32_from_string $x) (i32_from_string $y))))))
     (+ (exec (warmr_conj c342 conj_abs_0rl)
          (, (conj_cand_ready $os (($p (var $x) (var $y)) ($p $b (var $y)) ($p (var $x) $a)) $kv 3))
          (O (pure (conj_abs_reject $os (($p (var $x) (var $y)) ($p $b (var $y)) ($p (var $x) $a)) $ne) $ne
               (ne_i32 (i32_from_string $x) (i32_from_string $y))))))
     (+ (exec (warmr_conj c342 conj_abs_1lr)
          (, (conj_cand_ready $os (($p (var $x) $a) ($p (var $x) (var $y)) ($p $b (var $y))) $kv 3))
          (O (pure (conj_abs_reject $os (($p (var $x) $a) ($p (var $x) (var $y)) ($p $b (var $y))) $ne) $ne
               (ne_i32 (i32_from_string $x) (i32_from_string $y))))))
     (+ (exec (warmr_conj c342 conj_abs_1rl)
          (, (conj_cand_ready $os (($p $b (var $y)) ($p (var $x) (var $y)) ($p (var $x) $a)) $kv 3))
          (O (pure (conj_abs_reject $os (($p $b (var $y)) ($p (var $x) (var $y)) ($p (var $x) $a)) $ne) $ne
               (ne_i32 (i32_from_string $x) (i32_from_string $y))))))
     (+ (exec (warmr_conj c342 conj_abs_2lr)
          (, (conj_cand_ready $os (($p (var $x) $a) ($p $b (var $y)) ($p (var $x) (var $y))) $kv 3))
          (O (pure (conj_abs_reject $os (($p (var $x) $a) ($p $b (var $y)) ($p (var $x) (var $y))) $ne) $ne
               (ne_i32 (i32_from_string $x) (i32_from_string $y))))))
     (+ (exec (warmr_conj c342 conj_abs_2rl)
          (, (conj_cand_ready $os (($p $b (var $y)) ($p (var $x) $a) ($p (var $x) (var $y))) $kv 3))
          (O (pure (conj_abs_reject $os (($p $b (var $y)) ($p (var $x) $a) ($p (var $x) (var $y))) $ne) $ne
               (ne_i32 (i32_from_string $x) (i32_from_string $y))))))
     (+ (exec (warmr_conj c344 conj_abs_drop)
          (, (conj_abs_reject $os $cand true)
             (conj_cand_ready $os $cand $kv 3))
          (O (- (conj_cand_ready $os $cand $kv 3))
             (- (conj_abs_reject $os $cand true)))))
     (+ (exec (warmr_conj c345 conj_abs_clean)
          (, (conj_abs_reject $os $cand $flag))
          (O (- (conj_abs_reject $os $cand $flag)))))))

;; -----------------------------------------------------------------------------
;; 2. Dual-Mode Support Evaluation (complete_match vs key_projected)
;; -----------------------------------------------------------------------------
;;Note: In M4, conj_eval_req will route through support-cache-gate when enabled.

;; Mode A: complete_match (MM2-aligned homomorphic valuation count)
(DEF conj_eval_complete_fn
  (, (CONJ_SUPPORT_MODE complete_match)
     (conj_eval_req $size $conjunct $key_var))
  (O (- (conj_eval_req $size $conjunct $key_var))
     (+ (conj_support_result $size $conjunct $key_var 0))
     (pure
       (exec (warmr_conj c112 conj_run_complete_count)
         $query
         (O (count (conj_support_result $size $conjunct $key_var $cnt) $cnt $query)
            (- (conj_support_result $size $conjunct $key_var 0))))
       $query
       (indices_to_vars (cons , (' $conjunct))))))

;; Mode B: key_projected (WARMR distinct key bindings over CONJ_KEY_PRED)
;; Builds a variable-free safe identifier ($safe_tag, $kv_safe) mapping (var i) -> (kv i)
;; so indices_to_vars only binds $key_var into $K and never corrupts $conjunct!
(DEF conj_eval_key_fn
  (, (CONJ_SUPPORT_MODE key_projected)
     (CONJ_KEY_PRED $kpred)
     (conj_eval_req $size $conjunct (var $ki))
     (DEF conj_tag_cl_done_fn $dp $dt)
     (DEF conj_tag_cl_next_fn $np $nt))
  (O (- (conj_eval_req $size $conjunct (var $ki)))
     (+ (conj_key_safe_kv $size $conjunct (var $ki) (kv $ki)))
     (+ (conj_tag_cl_state $size $conjunct (var $ki) $conjunct ()))
     (+ (exec (warmr_conj c111 conj_tag_cl_done) $dp $dt))
     (+ (exec (warmr_conj c112 conj_tag_cl_next) $np $nt))))

(DEF conj_tag_cl_done_fn
  (, (conj_tag_cl_state $s $c $kv () $acc)
     (DEF conj_eval_key_ready_fn $krp $krt))
  (O (pure (conj_key_tagged $s $c $kv $safe_tag) $safe_tag (reverse (' $acc)))
     (- (conj_tag_cl_state $s $c $kv () $acc))
     (+ (exec (warmr_conj c122 conj_eval_key_ready) $krp $krt))))

(DEF conj_tag_cl_next_fn
  (, (conj_tag_cl_state $s $c $kv $rem $acc)
     (DEF conj_tag_cl_split_fn $spp $spt))
  (O (pure (conj_tag_cl_hd $s $c $kv $rem $acc $cl) $cl (car-atom (' $rem)))
     (pure (conj_tag_cl_tl $s $c $kv $rem $acc $rest) $rest (cdr-atom (' $rem)))
     (- (conj_tag_cl_state $s $c $kv $rem $acc))
     (+ (exec (warmr_conj c113 conj_tag_cl_split) $spp $spt))))

(DEF conj_tag_cl_split_fn
  (, (conj_tag_cl_hd $s $c $kv $rem $acc $cl)
     (conj_tag_cl_tl $s $c $kv $rem $acc $rest)
     (DEF conj_tag_arg_done_fn $adp $adt)
     (DEF conj_tag_arg_next_fn $anp $ant))
  (O (pure (conj_tag_cl_pr $s $c $kv $rest $acc $cl $pred) $pred (car-atom (' $cl)))
     (pure (conj_tag_cl_ar $s $c $kv $rest $acc $cl $args) $args (cdr-atom (' $cl)))
     (- (conj_tag_cl_hd $s $c $kv $rem $acc $cl))
     (- (conj_tag_cl_tl $s $c $kv $rem $acc $rest))
     (+ (exec (warmr_conj c114 conj_tag_cl_push_argstate)
          (, (conj_tag_cl_pr $ss $cc $kk $rr $aa $ccl $pp)
             (conj_tag_cl_ar $ss $cc $kk $rr $aa $ccl $aargs))
          (O (+ (conj_tag_arg_state $ss $cc $kk $rr $aa $pp $aargs ()))
             (- (conj_tag_cl_pr $ss $cc $kk $rr $aa $ccl $pp))
             (- (conj_tag_cl_ar $ss $cc $kk $rr $aa $ccl $aargs))
             (+ (exec (warmr_conj c115 conj_tag_arg_done) $adp $adt))
             (+ (exec (warmr_conj c118 conj_tag_arg_next) $anp $ant)))))))

(DEF conj_tag_arg_done_fn
  (, (conj_tag_arg_state $s $c $kv $cl_r $acc_c $pr () $aa)
     (DEF conj_tag_cl_done_fn $dp $dt)
     (DEF conj_tag_cl_next_fn $np $nt))
  (O (pure (conj_tag_args_rev $s $c $kv $cl_r $acc_c $pr $rev_args) $rev_args (reverse (' $aa)))
     (- (conj_tag_arg_state $s $c $kv $cl_r $acc_c $pr () $aa))
     (+ (exec (warmr_conj c116 conj_tag_cl_mk)
          (, (conj_tag_args_rev $ss $cc $kk $cr $ac $pp $ra))
          (O (pure (conj_tag_cl_built $ss $cc $kk $cr $ac $built) $built (append (' (($pp) $ra))))
             (- (conj_tag_args_rev $ss $cc $kk $cr $ac $pp $ra)))))
     (+ (exec (warmr_conj c117 conj_tag_cl_push)
          (, (conj_tag_cl_built $ss $cc $kk $cr $ac $blt))
          (O (pure (conj_tag_cl_state $ss $cc $kk $cr $new_acc) $new_acc (append (' (($blt) $ac))))
             (- (conj_tag_cl_built $ss $cc $kk $cr $ac $blt))
             (+ (exec (warmr_conj c111 conj_tag_cl_done) $dp $dt))
             (+ (exec (warmr_conj c112 conj_tag_cl_next) $np $nt)))))))

(DEF conj_tag_arg_next_fn
  (, (conj_tag_arg_state $s $c $kv $cl_r $acc_c $pr $ar $aa)
     (DEF conj_tag_arg_eval_fn $aep $aet))
  (O (pure (conj_tag_arg_hd $s $c $kv $cl_r $acc_c $pr $ar $aa $hd) $hd (car-atom (' $ar)))
     (pure (conj_tag_arg_tl $s $c $kv $cl_r $acc_c $pr $ar $aa $tl) $tl (cdr-atom (' $ar)))
     (- (conj_tag_arg_state $s $c $kv $cl_r $acc_c $pr $ar $aa))
     (+ (exec (warmr_conj c119 conj_tag_arg_eval) $aep $aet))))

(DEF conj_tag_arg_eval_fn
  (, (conj_tag_arg_hd $s $c $kv $cl_r $acc_c $pr $ar $aa $hd)
     (conj_tag_arg_tl $s $c $kv $cl_r $acc_c $pr $ar $aa $tl)
     (DEF conj_tag_arg_dispatch_fn $adp $adt))
  (O (pure (conj_tag_arg_isv $s $c $kv $cl_r $acc_c $pr $ar $aa $hd $iv) $iv
       (i8_to_string (is_var (' $hd))))
     (+ (exec (warmr_conj c120 conj_tag_arg_dispatch) $adp $adt))))

(DEF conj_tag_arg_dispatch_fn
  (, (conj_tag_arg_isv $s $c $kv $cl_r $acc_c $pr $ar $aa $hd $iv)
     (DEF conj_tag_arg_done_fn $adp $adt)
     (DEF conj_tag_arg_next_fn $anp $ant))
  (O (+ (exec (warmr_conj c121 conj_tag_arg_is_var)
          (, (conj_tag_arg_isv $ss $cc $kk $cr $ac $pr $ar $aa (var $vi) 1)
             (conj_tag_arg_hd $ss $cc $kk $cr $ac $pr $ar $aa (var $vi))
             (conj_tag_arg_tl $ss $cc $kk $cr $ac $pr $ar $aa $tl))
          (O (pure (conj_tag_arg_state $ss $cc $kk $cr $ac $pr $tl $naa) $naa (append (' (((kv $vi)) $aa))))
             (- (conj_tag_arg_isv $ss $cc $kk $cr $ac $pr $ar $aa (var $vi) 1))
             (- (conj_tag_arg_hd $ss $cc $kk $cr $ac $pr $ar $aa (var $vi)))
             (- (conj_tag_arg_tl $ss $cc $kk $cr $ac $pr $ar $aa $tl))
             (+ (exec (warmr_conj c115 conj_tag_arg_done) $adp $adt))
             (+ (exec (warmr_conj c118 conj_tag_arg_next) $anp $ant)))))
     (+ (exec (warmr_conj c121 conj_tag_arg_is_const)
          (, (conj_tag_arg_isv $ss $cc $kk $cr $ac $pr $ar $aa $hd 0)
             (conj_tag_arg_hd $ss $cc $kk $cr $ac $pr $ar $aa $hd)
             (conj_tag_arg_tl $ss $cc $kk $cr $ac $pr $ar $aa $tl))
          (O (pure (conj_tag_arg_state $ss $cc $kk $cr $ac $pr $tl $naa) $naa (append (' (($hd) $aa))))
             (- (conj_tag_arg_isv $ss $cc $kk $cr $ac $pr $ar $aa $hd 0))
             (- (conj_tag_arg_hd $ss $cc $kk $cr $ac $pr $ar $aa $hd))
             (- (conj_tag_arg_tl $ss $cc $kk $cr $ac $pr $ar $aa $tl))
             (+ (exec (warmr_conj c115 conj_tag_arg_done) $adp $adt))
             (+ (exec (warmr_conj c118 conj_tag_arg_next) $anp $ant)))))))

(DEF conj_eval_key_ready_fn
  (, (CONJ_KEY_PRED $kpred)
     (conj_key_tagged $size $conjunct $key_var $safe_tag)
     (conj_key_safe_kv $size $conjunct $key_var $kv_safe)
     (DEF conj_eval_key_spawn_fn $ksp $kst))
  (O (- (conj_key_tagged $size $conjunct $key_var $safe_tag))
     (- (conj_key_safe_kv $size $conjunct $key_var $kv_safe))
     (+ (conj_key_pending $size $conjunct $key_var $safe_tag $kv_safe))
     (+ (conj_key_clean_req $safe_tag $kv_safe))
     (pure (conj_key_qlist $size $conjunct $key_var $safe_tag $kv_safe $kq) $kq
       (cons , (append (' ((($kpred $key_var)) $conjunct)))))
     (+ (exec (warmr_conj c123 conj_eval_key_spawn) $ksp $kst))))

(DEF conj_eval_key_spawn_fn
  (, (conj_key_qlist $size $conjunct $key_var $safe_tag $kv_safe $kq))
  (O (- (conj_key_qlist $size $conjunct $key_var $safe_tag $kv_safe $kq))
     (pure $kexec $kexec
       (indices_to_vars (' (exec (warmr_conj c124 conj_emit_key_wit) $kq (O (+ (conj_key_wit $safe_tag $kv_safe $key_var)))))))))

(DEF conj_eval_key_count_fn
  (, (conj_key_pending $size $conjunct $key_var $safe_tag $kv_safe)
     (conj_key_wit $safe_tag $kv_safe $k))
  (O (count (conj_support_result $size $conjunct $key_var $cnt) $cnt $k)
     (- (conj_key_pending $size $conjunct $key_var $safe_tag $kv_safe))))

(DEF conj_eval_key_zero_fn
  (, (conj_key_pending $size $conjunct $key_var $safe_tag $kv_safe))
  (O (+ (conj_support_result $size $conjunct $key_var 0))
     (- (conj_key_pending $size $conjunct $key_var $safe_tag $kv_safe))))

(DEF conj_eval_key_clean_fn
  (, (conj_key_clean_req $safe_tag $kv_safe)
     (conj_key_wit $safe_tag $kv_safe $k))
  (O (- (conj_key_wit $safe_tag $kv_safe $k))))

(DEF conj_eval_key_clean_req_fn
  (, (conj_key_clean_req $safe_tag $kv_safe))
  (O (- (conj_key_clean_req $safe_tag $kv_safe))))

;; -----------------------------------------------------------------------------
;; 3. Run-End Support Cache Statistics Summary & Cleanup (c950..c958)
;; -----------------------------------------------------------------------------
(exec (warmr_conj c950 conj_stats_hits)
  (, (conj_hit_stats_pend)
     (conj_active_cache_scope $scope)
     (conj_cache_hit_ev $scope $ev))
  (O (count (support_cache_hits $scope $nh) $nh $ev)
     (- (conj_hit_stats_pend))))

(exec (warmr_conj c950 conj_stats_misses)
  (, (conj_miss_stats_pend)
     (conj_active_cache_scope $scope)
     (conj_cache_miss_ev $scope $ev))
  (O (count (support_cache_misses $scope $nm) $nm $ev)
     (- (conj_miss_stats_pend))))

(exec (warmr_conj c952 conj_stats_zero_hits)
  (, (conj_hit_stats_pend)
     (conj_active_cache_scope $scope))
  (O (+ (support_cache_hits $scope 0))
     (- (conj_hit_stats_pend))))

(exec (warmr_conj c952 conj_stats_zero_misses)
  (, (conj_miss_stats_pend)
     (conj_active_cache_scope $scope))
  (O (+ (support_cache_misses $scope 0))
     (- (conj_miss_stats_pend))))

(exec (warmr_conj c958 conj_stats_clean_hits)
  (, (conj_cache_hit_ev $scope $ev))
  (O (- (conj_cache_hit_ev $scope $ev))))

(exec (warmr_conj c958 conj_stats_clean_misses)
  (, (conj_cache_miss_ev $scope $ev))
  (O (- (conj_cache_miss_ev $scope $ev))))

(exec (warmr_conj c958 conj_stats_clean_scope)
  (, (conj_active_cache_scope $scope))
  (O (- (conj_active_cache_scope $scope))))
