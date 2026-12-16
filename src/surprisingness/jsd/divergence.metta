;; =============================================================================
;; src/surprisingness/jsd/divergence.metta
;; =============================================================================
;; Purpose:
;;   Computes discrete base-2 Kullback-Leibler divergence KLD(P || Q) from
;;   cumulative distribution vectors (CDFs) by taking bin probability masses
;;   dp = P[i] - P[i-1], dq = Q[i] - Q[i-1] with 1e-32 zero guards, and
;;   derives symmetric Jensen-Shannon divergence:
;;     D_JS(P || Q) = 0.5 * (KLD(P || M) + KLD(Q || M))   (in bits)
;;
;; Outputs:
;;   (jsd-kld-of $left_cdf $right_cdf $kld)
;;   (jsd-kld-size-mismatch $left_cdf $right_cdf)
;;   (jsd-divergence-of $left_tv $right_tv $bins $divergence)
;;   (jsd-divergence-of $left_tv $right_tv $divergence)
;;
;; Priority Namespace: warmr_surp s315..s325
;; =============================================================================

(exec (warmr_surp s315 do_jsd_kld_requests)
  (, (do-jsd-request $left_tv $right_tv $bins)
     (jsd-cdf-of $left_tv $bins $left_cdf)
     (jsd-cdf-of $right_tv $bins $right_cdf)
     (jsd-average-cdf-of $left_cdf $right_cdf $mid_cdf))
  (O (+ (jsd-kld-request $left_cdf $mid_cdf))
     (+ (jsd-kld-request $right_cdf $mid_cdf))))

;; Size check for any KLD request
(exec (warmr_surp s316 jsd_kld_size_check)
  (, (jsd-kld-request $left $right)
     (DEF jsd_kld_size_dispatch_fn $dp $dt))
  (O (pure (jsd-kld-lsize $left $right $ls) $ls (size-atom (' $left)))
     (pure (jsd-kld-rsize $left $right $rs) $rs (size-atom (' $right)))
     (+ (exec (warmr_surp s317 jsd_kld_size_dispatch) $dp $dt))))

(DEF jsd_kld_size_dispatch_fn
  (, (jsd-kld-lsize $left $right $ls)
     (jsd-kld-rsize $left $right $rs)
     (DEF jsd_kld_start_fn $sp $st)
     (DEF jsd_kld_mismatch_fn $mp $mt))
  (O (pure (jsd-kld-size-match $left $right $ok) $ok
       (eq_i64 (i64_from_string $ls) (i64_from_string $rs)))
     (- (jsd-kld-lsize $left $right $ls))
     (- (jsd-kld-rsize $left $right $rs))
     (+ (exec (warmr_surp s318 jsd_kld_mismatch) $mp $mt))
     (+ (exec (warmr_surp s318 jsd_kld_start) $sp $st))))

(DEF jsd_kld_mismatch_fn
  (, (jsd-kld-size-match $left $right false))
  (O (- (jsd-kld-size-match $left $right false))
     (+ (jsd-kld-size-mismatch $left $right))))

(DEF jsd_kld_start_fn
  (, (jsd-kld-request $left $right)
     (jsd-kld-size-match $left $right true)
     (DEF jsd_kld_done_fn $dp $dt)
     (DEF jsd_kld_step_fn $stp $stt))
  (O (- (jsd-kld-size-match $left $right true))
     (+ (jsd-kld-acc $left $right $left $right 0.0 0.0 0.0))
     (+ (exec (warmr_surp s319 jsd_kld_done) $dp $dt))
     (+ (exec (warmr_surp s320 jsd_kld_step) $stp $stt))))

(DEF jsd_kld_done_fn
  (, (jsd-kld-acc $left $right () () $ll $lr $sum))
  (O (- (jsd-kld-acc $left $right () () $ll $lr $sum))
     (+ (jsd-kld-of $left $right $sum))))

(DEF jsd_kld_step_fn
  (, (jsd-kld-acc $left $right $lrem $rrem $ll $lr $sum)
     (DEF jsd_kld_prob_fn $pp $pt))
  (O (pure (jsd-kld-lhd $left $right $lrem $rrem $lh) $lh (car-atom (' $lrem)))
     (pure (jsd-kld-rhd $left $right $lrem $rrem $rh) $rh (car-atom (' $rrem)))
     (pure (jsd-kld-ltl $left $right $lrem $rrem $lt) $lt (cdr-atom (' $lrem)))
     (pure (jsd-kld-rtl $left $right $lrem $rrem $rt) $rt (cdr-atom (' $rrem)))
     (- (jsd-kld-acc $left $right $lrem $rrem $ll $lr $sum))
     (+ (jsd-kld-pend $left $right $lrem $rrem $ll $lr $sum))
     (+ (exec (warmr_surp s321 jsd_kld_prob) $pp $pt))))

(DEF jsd_kld_prob_fn
  (, (jsd-kld-pend $left $right $lrem $rrem $ll $lr $sum)
     (jsd-kld-lhd $left $right $lrem $rrem $lh)
     (jsd-kld-rhd $left $right $lrem $rrem $rh)
     (jsd-kld-ltl $left $right $lrem $rrem $lt)
     (jsd-kld-rtl $left $right $lrem $rrem $rt)
     (DEF jsd_kld_branch_fn $bp $bt))
  (O (pure (jsd-kld-lp $left $right $lt $rt $lh $rh $sum $lp) $lp
       (f64_to_string (sub_f64 (f64_from_string $lh) (f64_from_string $ll))))
     (pure (jsd-kld-rp $left $right $lt $rt $lh $rh $sum $rp) $rp
       (f64_to_string (sub_f64 (f64_from_string $rh) (f64_from_string $lr))))
     (pure (jsd-kld-lpos $left $right $lt $rt $lh $rh $sum $lpos) $lpos
       (gt_f64 (sub_f64 (f64_from_string $lh) (f64_from_string $ll)) (f64_from_string 1e-32)))
     (pure (jsd-kld-rpos $left $right $lt $rt $lh $rh $sum $rpos) $rpos
       (gt_f64 (sub_f64 (f64_from_string $rh) (f64_from_string $lr)) (f64_from_string 1e-32)))
     (- (jsd-kld-pend $left $right $lrem $rrem $ll $lr $sum))
     (- (jsd-kld-lhd $left $right $lrem $rrem $lh))
     (- (jsd-kld-rhd $left $right $lrem $rrem $rh))
     (- (jsd-kld-ltl $left $right $lrem $rrem $lt))
     (- (jsd-kld-rtl $left $right $lrem $rrem $rt))
     (+ (jsd-kld-state $left $right $lt $rt $lh $rh $sum))
     (+ (exec (warmr_surp s322 jsd_kld_branch) $bp $bt))))

(DEF jsd_kld_branch_fn
  (, (jsd-kld-state $left $right $lt $rt $lh $rh $sum)
     (jsd-kld-lp $left $right $lt $rt $lh $rh $sum $lp)
     (jsd-kld-rp $left $right $lt $rt $lh $rh $sum $rp)
     (DEF jsd_kld_use_fn $up $ut)
     (DEF jsd_kld_skip_l_fn $slp $slt)
     (DEF jsd_kld_skip_r_fn $srp $srt)
     (DEF jsd_kld_continue_fn $cp $ct))
  (O (+ (exec (warmr_surp s323 jsd_kld_use) $up $ut))
     (+ (exec (warmr_surp s323 jsd_kld_skip_l) $slp $slt))
     (+ (exec (warmr_surp s323 jsd_kld_skip_r) $srp $srt))
     (+ (exec (warmr_surp s324 jsd_kld_continue) $cp $ct))))

(DEF jsd_kld_use_fn
  (, (jsd-kld-state $l $r $lt $rt $lh $rh $sm)
     (jsd-kld-lp $l $r $lt $rt $lh $rh $sm $lp)
     (jsd-kld-rp $l $r $lt $rt $lh $rh $sm $rp)
     (jsd-kld-lpos $l $r $lt $rt $lh $rh $sm true)
     (jsd-kld-rpos $l $r $lt $rt $lh $rh $sm true))
  (O (pure (jsd-kld-contrib $l $r $lt $rt $lh $rh $sm $term) $term
       (f64_to_string
         (product_f64 (f64_from_string $lp)
           (log2_f64 (div_f64 (f64_from_string $lp) (f64_from_string $rp))))))
     (- (jsd-kld-lpos $l $r $lt $rt $lh $rh $sm true))
     (- (jsd-kld-rpos $l $r $lt $rt $lh $rh $sm true))))

(DEF jsd_kld_skip_l_fn
  (, (jsd-kld-state $l $r $lt $rt $lh $rh $sm)
     (jsd-kld-lpos $l $r $lt $rt $lh $rh $sm false)
     (jsd-kld-rpos $l $r $lt $rt $lh $rh $sm $rpos))
  (O (+ (jsd-kld-contrib $l $r $lt $rt $lh $rh $sm 0.0))
     (- (jsd-kld-lpos $l $r $lt $rt $lh $rh $sm false))
     (- (jsd-kld-rpos $l $r $lt $rt $lh $rh $sm $rpos))))

(DEF jsd_kld_skip_r_fn
  (, (jsd-kld-state $l $r $lt $rt $lh $rh $sm)
     (jsd-kld-lpos $l $r $lt $rt $lh $rh $sm true)
     (jsd-kld-rpos $l $r $lt $rt $lh $rh $sm false))
  (O (+ (jsd-kld-contrib $l $r $lt $rt $lh $rh $sm 0.0))
     (- (jsd-kld-lpos $l $r $lt $rt $lh $rh $sm true))
     (- (jsd-kld-rpos $l $r $lt $rt $lh $rh $sm false))))

(DEF jsd_kld_continue_fn
  (, (jsd-kld-state $l $r $lt $rt $lh $rh $sm)
     (jsd-kld-lp $l $r $lt $rt $lh $rh $sm $lp)
     (jsd-kld-rp $l $r $lt $rt $lh $rh $sm $rp)
     (jsd-kld-contrib $l $r $lt $rt $lh $rh $sm $term)
     (DEF jsd_kld_done_fn $dp $dt)
     (DEF jsd_kld_step_fn $stp $stt))
  (O (pure (jsd-kld-acc $l $r $lt $rt $lh $rh $ns) $ns
       (f64_to_string (sum_f64 (f64_from_string $sm) (f64_from_string $term))))
     (- (jsd-kld-state $l $r $lt $rt $lh $rh $sm))
     (- (jsd-kld-lp $l $r $lt $rt $lh $rh $sm $lp))
     (- (jsd-kld-rp $l $r $lt $rt $lh $rh $sm $rp))
     (- (jsd-kld-contrib $l $r $lt $rt $lh $rh $sm $term))
     (+ (exec (warmr_surp s319 jsd_kld_done) $dp $dt))
     (+ (exec (warmr_surp s320 jsd_kld_step) $stp $stt))))

;; Compute symmetric Jensen-Shannon divergence = 0.5 * (KLD(L || M) + KLD(R || M))
(exec (warmr_surp s325 jsd_divergence_compute)
  (, (do-jsd-request $left_tv $right_tv $bins)
     (jsd-cdf-of $left_tv $bins $left_cdf)
     (jsd-cdf-of $right_tv $bins $right_cdf)
     (jsd-average-cdf-of $left_cdf $right_cdf $mid_cdf)
     (jsd-kld-of $left_cdf $mid_cdf $lkld)
     (jsd-kld-of $right_cdf $mid_cdf $rkld))
  (O (pure (jsd-divergence-of $left_tv $right_tv $bins $div) $div
       (f64_to_string
         (max_f64
           (f64_from_string 0.0)
           (div_f64
             (sum_f64 (f64_from_string $lkld) (f64_from_string $rkld))
             (f64_from_string 2.0)))))
     (pure (jsd-divergence-of $left_tv $right_tv $div2) $div2
       (f64_to_string
         (max_f64
           (f64_from_string 0.0)
           (div_f64
             (sum_f64 (f64_from_string $lkld) (f64_from_string $rkld))
             (f64_from_string 2.0)))))))
