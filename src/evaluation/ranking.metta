;; =============================================================================
;; src/evaluation/ranking.metta
;; =============================================================================
;; Purpose:
;;   1. Optional WARMR -> Surprisingness Bridge (WARMR_SURP_BRIDGE TRUE):
;;      Unwraps WARMR (const <val>) markers inside candidate_frequent bodies so
;;      standard WARMR frequent patterns can be evaluated directly by
;;      src/surprisingness/*.metta without running conjunction expansion.
;;   2. Deterministic Competition Ranking (RANK_BY <criterion>):
;;      Supports ranking by `support` or by any surprisingness method
;;      (`isurp`, `jsd`, `surprisingness-i`, `surprisingness-ii`, `score`),
;;      without ever combining scores silently.
;;      Emits: (ranked_pattern <rank> <criterion> <pattern> <val> <meta>)
;;
;; Priority Namespaces:
;;   warmr_b b010..b030  (runs after warmr 700, before warmr_conj / warmr_surp)
;;   warmr_z_eval e100..e130  (runs after all surprisingness computations)
;; =============================================================================

;; -----------------------------------------------------------------------------
;; 1. WARMR Candidate -> SURP_PATTERN Unwrapper Bridge (warmr_b b010..b030)
;; -----------------------------------------------------------------------------
(exec (warmr_b b010 bridge_start)
  (, (WARMR_SURP_BRIDGE TRUE)
     (candidate_frequent $cid $sup)
     (candidate $cid $len $body $types $parent)
     (DEF bridge_cl_done_fn $dp $dt)
     (DEF bridge_cl_next_fn $np $nt))
  (O (+ (bridge-cl-state $cid $sup $body ()))
     (+ (exec (warmr_b b012 bridge_cl_done) $dp $dt))
     (+ (exec (warmr_b b014 bridge_cl_next) $np $nt))))

(DEF bridge_cl_done_fn
  (, (bridge-cl-state $cid $sup () $acc))
  (O (pure (bridge-rev-cls $cid $sup $unwrapped) $unwrapped (reverse (' $acc)))
     (- (bridge-cl-state $cid $sup () $acc))
     (+ (exec (warmr_b b025 bridge_emit_surp)
          (, (bridge-rev-cls $c $s $uw))
          (O (- (bridge-rev-cls $c $s $uw))
             (+ (SURP_PATTERN $uw $s)))))))

(DEF bridge_cl_next_fn
  (, (bridge-cl-state $cid $sup $rem $acc)
     (DEF bridge_cl_split_fn $spp $spt))
  (O (pure (bridge-cl-hd $cid $sup $rem $acc $cl) $cl (car-atom (' $rem)))
     (pure (bridge-cl-tl $cid $sup $rem $acc $rest) $rest (cdr-atom (' $rem)))
     (- (bridge-cl-state $cid $sup $rem $acc))
     (+ (exec (warmr_b b015 bridge_cl_split) $spp $spt))))

(DEF bridge_cl_split_fn
  (, (bridge-cl-hd $cid $sup $rem $acc $cl)
     (bridge-cl-tl $cid $sup $rem $acc $rest)
     (DEF bridge_arg_done_fn $adp $adt)
     (DEF bridge_arg_next_fn $anp $ant))
  (O (pure (bridge-cl-pr $cid $sup $rest $acc $cl $pred) $pred (car-atom (' $cl)))
     (pure (bridge-cl-ar $cid $sup $rest $acc $cl $args) $args (cdr-atom (' $cl)))
     (- (bridge-cl-hd $cid $sup $rem $acc $cl))
     (- (bridge-cl-tl $cid $sup $rem $acc $rest))
     (+ (exec (warmr_b b016 bridge_cl_push_argstate)
          (, (bridge-cl-pr $c $s $r $a $cll $pp)
             (bridge-cl-ar $c $s $r $a $cll $aa))
          (O (+ (bridge-arg-state $c $s $r $a $pp $aa ()))
             (- (bridge-cl-pr $c $s $r $a $cll $pp))
             (- (bridge-cl-ar $c $s $r $a $cll $aa))
             (+ (exec (warmr_b b017 bridge_arg_done) $adp $adt))
             (+ (exec (warmr_b b018 bridge_arg_next) $anp $ant)))))))

(DEF bridge_arg_done_fn
  (, (bridge-arg-state $cid $sup $rest $acc $pr () $aa)
     (DEF bridge_cl_done_fn $dp $dt)
     (DEF bridge_cl_next_fn $np $nt))
  (O (pure (bridge-args-rev $cid $sup $rest $acc $pr $ra) $ra (reverse (' $aa)))
     (- (bridge-arg-state $cid $sup $rest $acc $pr () $aa))
     (+ (exec (warmr_b b019 bridge_cl_mk)
          (, (bridge-args-rev $c $s $r $a $pp $ra))
          (O (pure (bridge-cl-built $c $s $r $a $blt) $blt (append (' (($pp) $ra))))
             (- (bridge-args-rev $c $s $r $a $pp $ra)))))
     (+ (exec (warmr_b b020 bridge_cl_push)
          (, (bridge-cl-built $c $s $r $a $blt))
          (O (pure (bridge-cl-state $c $s $r $na) $na (append (' (($blt) $a))))
             (- (bridge-cl-built $c $s $r $a $blt))
             (+ (exec (warmr_b b012 bridge_cl_done) $dp $dt))
             (+ (exec (warmr_b b014 bridge_cl_next) $np $nt)))))))

(DEF bridge_arg_next_fn
  (, (bridge-arg-state $cid $sup $rest $acc $pr $ar $aa)
     (DEF bridge_arg_unwrap_fn $up $ut))
  (O (pure (bridge-arg-hd $cid $sup $rest $acc $pr $ar $aa $hd) $hd (car-atom (' $ar)))
     (pure (bridge-arg-tl $cid $sup $rest $acc $pr $ar $aa $tl) $tl (cdr-atom (' $ar)))
     (- (bridge-arg-state $cid $sup $rest $acc $pr $ar $aa))
     (+ (exec (warmr_b b021 bridge_arg_unwrap) $up $ut))))

(DEF bridge_arg_unwrap_fn
  (, (bridge-arg-hd $cid $sup $rest $acc $pr $ar $aa $hd)
     (bridge-arg-tl $cid $sup $rest $acc $pr $ar $aa $tl)
     (DEF bridge_arg_done_fn $adp $adt)
     (DEF bridge_arg_next_fn $anp $ant))
  (O (+ (exec (warmr_b b022 bridge_unwrap_const)
          (, (bridge-arg-hd $c $s $r $a $p $ar0 $aa0 (const $val))
             (bridge-arg-tl $c $s $r $a $p $ar0 $aa0 $tl0))
          (O (pure (bridge-arg-state $c $s $r $a $p $tl0 $naa) $naa (append (' (($val) $aa0))))
             (- (bridge-arg-hd $c $s $r $a $p $ar0 $aa0 (const $val)))
             (- (bridge-arg-tl $c $s $r $a $p $ar0 $aa0 $tl0))
             (+ (exec (warmr_b b017 bridge_arg_done) $adp $adt))
             (+ (exec (warmr_b b018 bridge_arg_next) $anp $ant)))))
     (+ (exec (warmr_b b023 bridge_keep_arg)
          (, (bridge-arg-hd $c $s $r $a $p $ar0 $aa0 $h0)
             (bridge-arg-tl $c $s $r $a $p $ar0 $aa0 $tl0))
          (O (pure (bridge-arg-state $c $s $r $a $p $tl0 $naa) $naa (append (' (($h0) $aa0))))
             (- (bridge-arg-hd $c $s $r $a $p $ar0 $aa0 $h0))
             (- (bridge-arg-tl $c $s $r $a $p $ar0 $aa0 $tl0))
             (+ (exec (warmr_b b017 bridge_arg_done) $adp $adt))
             (+ (exec (warmr_b b018 bridge_arg_next) $anp $ant)))))))

;; -----------------------------------------------------------------------------
;; 2. Deterministic Descending Competition Ranking (warmr_z_eval e100..e130)
;; -----------------------------------------------------------------------------
(exec (warmr_z_eval e100 rank_collect_support_conj)
  (, (RANK_BY support)
     (conj_frequent_pattern $sz $pat $sup))
  (O (+ (rank-item support $pat $sup (conj length $sz)))))

(exec (warmr_z_eval e100 rank_collect_support_warmr)
  (, (RANK_BY support)
     (warmr_pattern (id $cid) (length $len) (body $body) (absolute_support $sup) (relative_support $sup $tot) (classification frequent) (dataset $did) (min_support $ms)))
  (O (+ (rank-item support $body $sup (warmr id $cid length $len)))))

;; Collect from unified_surp_result (1-, 2-, 3-item configs) into uniform (rank_surp_entry ...)
(exec (warmr_z_eval e098 rank_norm_surp_c1)
  (, (unified_surp_result (method $m) (pattern $pat) (support $sup) (expected $e) (actual $a) (score $score) (config $c1) (status ok)))
  (O (+ (rank_surp_entry $m $pat $score $sup))))

(exec (warmr_z_eval e098 rank_norm_surp_c2)
  (, (unified_surp_result (method $m) (pattern $pat) (support $sup) (expected $e) (actual $a) (score $score) (config $c1 $c2) (status ok)))
  (O (+ (rank_surp_entry $m $pat $score $sup))))

(exec (warmr_z_eval e098 rank_norm_surp_c3)
  (, (unified_surp_result (method $m) (pattern $pat) (support $sup) (expected $e) (actual $a) (score $score) (config $c1 $c2 $c3) (status ok)))
  (O (+ (rank_surp_entry $m $pat $score $sup))))

;; Collect matching RANK_BY <method> (or any method for RANK_BY score)
(exec (warmr_z_eval e100 rank_collect_method_exact)
  (, (RANK_BY $crit)
     (rank_surp_entry $crit $pat $score $sup))
  (O (+ (rank-cand $crit $pat $score (support $sup)))))

(exec (warmr_z_eval e100 rank_collect_any_score)
  (, (RANK_BY score)
     (rank_surp_entry $m $pat $score $sup))
  (O (+ (rank-cand score ($m $pat) $score (support $sup)))))

;; Filter out non-numeric na/Null scores before f64 comparison
(exec (warmr_z_eval e102 rank_drop_na)
  (, (rank-cand $crit $pat na $meta))
  (O (- (rank-cand $crit $pat na $meta))))

(exec (warmr_z_eval e102 rank_drop_null)
  (, (rank-cand $crit $pat Null $meta))
  (O (- (rank-cand $crit $pat Null $meta))))

(exec (warmr_z_eval e104 rank_accept_numeric)
  (, (rank-cand $crit $pat $score $meta))
  (O (- (rank-cand $crit $pat $score $meta))
     (+ (rank-item $crit $pat $score $meta))))

;; Pairwise strictly-greater count -> competition rank = 1 + |{other : val_other > val_self}|
(exec (warmr_z_eval e110 rank_compare_pairs)
  (, (rank-item $crit $p1 $v1 $m1)
     (rank-item $crit $p2 $v2 $m2))
  (O (pure (rank-gt? $crit $p1 $v1 $p2 $gt) $gt
       (gt_f64 (f64_from_string $v2) (f64_from_string $v1)))))

(exec (warmr_z_eval e112 rank_emit_better)
  (, (rank-gt? $crit $p1 $v1 $p2 true))
  (O (+ (rank-better $crit $p1 $p2))))

(exec (warmr_z_eval e115 rank_count_better)
  (, (rank-item $crit $p1 $v1 $m1)
     (rank-better $crit $p1 $p2))
  (O (count (rank-better-cnt $crit $p1 $bc) $bc $p2)))

(exec (warmr_z_eval e118 rank_zero_better)
  (, (rank-item $crit $p1 $v1 $m1))
  (O (+ (rank-better-cnt-zero $crit $p1))))

;; Resolve rank = 1 + better_cnt (prefer actual count if present; else rank = 1)
(exec (warmr_z_eval e120 rank_emit_with_cnt)
  (, (rank-item $crit $p1 $v1 $m1)
     (rank-better-cnt $crit $p1 $bc))
  (O (pure (ranked_pattern $rk $crit $p1 $v1 $m1) $rk
       (i64_to_string (sum_i64 (i64_from_string $bc) (i64_from_string 1))))
     (- (rank-better-cnt-zero $crit $p1))))

(exec (warmr_z_eval e122 rank_emit_top)
  (, (rank-item $crit $p1 $v1 $m1)
     (rank-better-cnt-zero $crit $p1))
  (O (+ (ranked_pattern 1 $crit $p1 $v1 $m1))
     (- (rank-better-cnt-zero $crit $p1))))
