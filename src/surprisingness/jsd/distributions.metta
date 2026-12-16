;; =============================================================================
;; src/surprisingness/jsd/distributions.metta
;; =============================================================================
;; Purpose:
;;   1. Converts second-order Beta truth values (STV / EMPTV) into uniformly
;;      discretized Beta CDF probability vectors (`jsd-cdf-of $tv $bins $cdf`).
;;   2. Computes the midpoint CDF M = 0.5 * (P + Q) (`jsd-average-cdf-of`)
;;      with explicit length-mismatch validation (`jsd-average-cdf-size-mismatch`).
;;
;; Priority Namespace: warmr_surp s296..s314
;; =============================================================================

(jsd-default-bins 10)

;; Accept WARMR alias requests as well as MM2 requests
(exec (warmr_surp s296 jsd_accept_alias_2)
  (, (DO_JSD_REQ $l $r))
  (O (+ (do-jsd-request $l $r))))

(exec (warmr_surp s296 jsd_accept_alias_3)
  (, (DO_JSD_REQ $l $r $b))
  (O (+ (do-jsd-request $l $r $b))))

(exec (warmr_surp s297 jsd_surp_request_bridge)
  (, (emp-tv-of $pattern $emp_tv)
     (est-tv-of $pattern $est_tv))
  (O (+ (do-jsd-request $emp_tv $est_tv))))

(exec (warmr_surp s298 do_jsd_default_request)
  (, (do-jsd-request $left_tv $right_tv)
     (jsd-default-bins $bins))
  (O (+ (do-jsd-request $left_tv $right_tv $bins))))

(exec (warmr_surp s299 do_jsd_cdf_requests)
  (, (do-jsd-request $left_tv $right_tv $bins))
  (O (+ (jsd-cdf-request $left_tv $bins))
     (+ (jsd-cdf-request $right_tv $bins))))

;; -----------------------------------------------------------------------------
;; 1. Beta CDF Sampling (s300..s306)
;; -----------------------------------------------------------------------------
(exec (warmr_surp s300 jsd_cdf_count)
  (, (jsd-cdf-request ($tag $s $c) $bins))
  (O (pure (jsd-tv-count ($tag $s $c) $cnt) $cnt
       (f64_to_string
         (div_f64
           (product_f64 (f64_from_string 800.0) (min_f64 (f64_from_string $c) (f64_from_string 0.9999998)))
           (sub_f64 (f64_from_string 1.0) (min_f64 (f64_from_string $c) (f64_from_string 0.9999998))))))))

(exec (warmr_surp s301 jsd_cdf_alpha_beta)
  (, (jsd-tv-count ($tag $s $c) $cnt))
  (O (pure (jsd-tv-alpha ($tag $s $c) $alpha) $alpha
       (f64_to_string
         (sum_f64 (f64_from_string 1.0) (product_f64 (f64_from_string $s) (f64_from_string $cnt)))))
     (pure (jsd-tv-beta ($tag $s $c) $beta) $beta
       (f64_to_string
         (sum_f64 (f64_from_string 1.0)
           (sub_f64 (f64_from_string $cnt) (product_f64 (f64_from_string $s) (f64_from_string $cnt))))))))

(exec (warmr_surp s302 jsd_cdf_start)
  (, (jsd-cdf-request $tv $bins)
     (jsd-tv-alpha $tv $alpha)
     (jsd-tv-beta $tv $beta)
     (DEF jsd_cdf_step_fn $sp $st))
  (O (+ (jsd-cdf-acc $tv $bins 1 ()))
     (+ (exec (warmr_surp s303 jsd_cdf_step) $sp $st))))

(DEF jsd_cdf_step_fn
  (, (jsd-cdf-acc $tv $bins $k $acc)
     (DEF jsd_cdf_branch_fn $bp $bt))
  (O (pure (jsd-cdf-done? $tv $bins $k $done) $done
       (gt_i64 (i64_from_string $k) (i64_from_string $bins)))
     (+ (exec (warmr_surp s304 jsd_cdf_branch) $bp $bt))))

(DEF jsd_cdf_branch_fn
  (, (jsd-cdf-done? $tv $bins $k $done)
     (DEF jsd_cdf_step_fn $sp $st))
  (O (+ (exec (warmr_surp s305 jsd_cdf_emit)
          (, (jsd-cdf-done? $t $b $kk true)
             (jsd-cdf-acc $t $b $kk $acc))
          (O (- (jsd-cdf-done? $t $b $kk true))
             (- (jsd-cdf-acc $t $b $kk $acc))
             (+ (jsd-cdf-of $t $b $acc)))))
     (+ (exec (warmr_surp s305 jsd_cdf_next)
          (, (jsd-cdf-done? $t $b $kk false)
             (jsd-cdf-acc $t $b $kk $acc)
             (jsd-tv-alpha $t $alpha)
             (jsd-tv-beta $t $beta))
          (O (pure (jsd-cdf-val $t $b $kk $cv) $cv
               (f64_to_string
                 (beta_cdf_f64
                   (f64_from_string $alpha)
                   (f64_from_string $beta)
                   (div_f64 (f64_from_string $kk) (f64_from_string $b)))))
             (pure (jsd-cdf-next-k $t $b $kk $nk) $nk
               (i64_to_string (sum_i64 (i64_from_string $kk) (i64_from_string 1))))
             (- (jsd-cdf-done? $t $b $kk false))
             (- (jsd-cdf-acc $t $b $kk $acc))
             (+ (jsd-cdf-acc-holder $t $b $kk $acc)))))
     (+ (exec (warmr_surp s306 jsd_cdf_push)
          (, (jsd-cdf-val $t $b $kk $cv)
             (jsd-cdf-next-k $t $b $kk $nk)
             (jsd-cdf-acc-holder $t $b $kk $acc))
          (O (pure (jsd-cdf-acc $t $b $nk $new_acc) $new_acc (append (' ($acc ($cv)))))
             (- (jsd-cdf-val $t $b $kk $cv))
             (- (jsd-cdf-next-k $t $b $kk $nk))
             (- (jsd-cdf-acc-holder $t $b $kk $acc))
             (+ (exec (warmr_surp s303 jsd_cdf_step) $sp $st)))))))

;; -----------------------------------------------------------------------------
;; 2. Midpoint Average CDF M = 0.5 * (P + Q) (s307..s314)
;; -----------------------------------------------------------------------------
(exec (warmr_surp s307 do_jsd_average_cdf_req)
  (, (do-jsd-request $left_tv $right_tv $bins)
     (jsd-cdf-of $left_tv $bins $left_cdf)
     (jsd-cdf-of $right_tv $bins $right_cdf))
  (O (+ (jsd-average-cdf-request $left_cdf $right_cdf))))

(exec (warmr_surp s308 jsd_avg_size_check)
  (, (jsd-average-cdf-request $left $right)
     (DEF jsd_avg_size_dispatch_fn $dp $dt))
  (O (pure (jsd-avg-lsize $left $right $ls) $ls (size-atom (' $left)))
     (pure (jsd-avg-rsize $left $right $rs) $rs (size-atom (' $right)))
     (+ (exec (warmr_surp s309 jsd_avg_size_dispatch) $dp $dt))))

(DEF jsd_avg_size_dispatch_fn
  (, (jsd-avg-lsize $left $right $ls)
     (jsd-avg-rsize $left $right $rs)
     (DEF jsd_avg_start_fn $sp $st)
     (DEF jsd_avg_mismatch_fn $mp $mt))
  (O (pure (jsd-avg-size-match $left $right $ok) $ok
       (eq_i64 (i64_from_string $ls) (i64_from_string $rs)))
     (- (jsd-avg-lsize $left $right $ls))
     (- (jsd-avg-rsize $left $right $rs))
     (+ (exec (warmr_surp s310 jsd_avg_mismatch) $mp $mt))
     (+ (exec (warmr_surp s310 jsd_avg_start) $sp $st))))

(DEF jsd_avg_mismatch_fn
  (, (jsd-avg-size-match $left $right false))
  (O (- (jsd-avg-size-match $left $right false))
     (+ (jsd-average-cdf-size-mismatch $left $right))))

(DEF jsd_avg_start_fn
  (, (jsd-average-cdf-request $left $right)
     (jsd-avg-size-match $left $right true)
     (DEF jsd_avg_done_fn $dp $dt)
     (DEF jsd_avg_step_fn $stp $stt))
  (O (- (jsd-avg-size-match $left $right true))
     (+ (jsd-avg-acc $left $right $left $right ()))
     (+ (exec (warmr_surp s311 jsd_avg_done) $dp $dt))
     (+ (exec (warmr_surp s312 jsd_avg_step) $stp $stt))))

(DEF jsd_avg_done_fn
  (, (jsd-avg-acc $left $right () () $mid))
  (O (- (jsd-avg-acc $left $right () () $mid))
     (+ (jsd-average-cdf-of $left $right $mid))))

(DEF jsd_avg_step_fn
  (, (jsd-avg-acc $left $right $lrem $rrem $acc)
     (DEF jsd_avg_resolve_fn $res_p $res_t))
  (O (pure (jsd-avg-lh $left $right $lrem $rrem $lh) $lh (car-atom (' $lrem)))
     (pure (jsd-avg-rh $left $right $lrem $rrem $rh) $rh (car-atom (' $rrem)))
     (pure (jsd-avg-lt $left $right $lrem $rrem $lt) $lt (cdr-atom (' $lrem)))
     (pure (jsd-avg-rt $left $right $lrem $rrem $rt) $rt (cdr-atom (' $rrem)))
     (- (jsd-avg-acc $left $right $lrem $rrem $acc))
     (+ (jsd-avg-pend $left $right $lrem $rrem $acc))
     (+ (exec (warmr_surp s313 jsd_avg_resolve) $res_p $res_t))))

(DEF jsd_avg_resolve_fn
  (, (jsd-avg-pend $left $right $lrem $rrem $acc)
     (jsd-avg-lh $left $right $lrem $rrem $lh)
     (jsd-avg-rh $left $right $lrem $rrem $rh)
     (jsd-avg-lt $left $right $lrem $rrem $lt)
     (jsd-avg-rt $left $right $lrem $rrem $rt)
     (DEF jsd_avg_push_fn $pp $pt))
  (O (pure (jsd-avg-val $left $right $lt $rt $acc $m) $m
       (f64_to_string
         (div_f64
           (sum_f64 (f64_from_string $lh) (f64_from_string $rh))
           (f64_from_string 2.0))))
     (- (jsd-avg-pend $left $right $lrem $rrem $acc))
     (- (jsd-avg-lh $left $right $lrem $rrem $lh))
     (- (jsd-avg-rh $left $right $lrem $rrem $rh))
     (- (jsd-avg-lt $left $right $lrem $rrem $lt))
     (- (jsd-avg-rt $left $right $lrem $rrem $rt))
     (+ (exec (warmr_surp s314 jsd_avg_push) $pp $pt))))

(DEF jsd_avg_push_fn
  (, (jsd-avg-val $l $r $ltl $rtl $ac $mv)
     (DEF jsd_avg_done_fn $dp $dt)
     (DEF jsd_avg_step_fn $stp $stt))
  (O (pure (jsd-avg-acc $l $r $ltl $rtl $new_acc) $new_acc (append (' ($ac ($mv)))))
     (- (jsd-avg-val $l $r $ltl $rtl $ac $mv))
     (+ (exec (warmr_surp s311 jsd_avg_done) $dp $dt))
     (+ (exec (warmr_surp s312 jsd_avg_step) $stp $stt))))
