;; =============================================================================
;; src/surprisingness/truth-values/estimated-truth.metta
;; =============================================================================
;; Purpose:
;;   Beta-binomial second-order estimated truth values following Paper B
;;   (Geisweiller & Goertzel) and Pattern-miner-mm2:
;;     1. TruthValue <-> Count conversions (DEFAULT_K = 800.0, CONF_MAX = 0.9999998)
;;     2. Beta(alpha, beta) moments: mean and variance (prior alpha=1.0, beta=1.0)
;;     3. Moment-matching mixture averaging (`avrg_tv`) and mode reconstruction (`mk_stv`)
;;     4. Partition-level `pro-tv-wout-joint-of`, `ji-tv-est-of`, `do-ji-tv-est-of`,
;;        and top-level `est-tv-of`.
;;
;; Priority Namespace: warmr_surp s125, s160..s240
;; =============================================================================

(tv-default-k 800.0)
(tv-confidence-max 0.9999998)
(tv-prior-alpha 1.0)
(tv-prior-beta 1.0)

;; Standalone requests integration
(exec (warmr_surp s160 tv_accept_standalone_beta)
  (, (TV_BETA_REQ $tv))
  (O (+ (tv-beta-request $tv))))

(exec (warmr_surp s160 tv_accept_standalone_avrg)
  (, (AVRG_TV_REQ $tv_list))
  (O (+ (avrg-tv-request $tv_list))))

(exec (warmr_surp s160 tv_accept_standalone_mk_stv)
  (, (MK_STV_REQ $mean $var))
  (O (+ (mk-stv-request $mean $var))))

;; Request est-tv computation whenever ISurp pattern + partitions exist
(exec (warmr_surp s125 est_tv_request_init)
  (, (isurp-pattern $pattern $support)
     (ji-prob-partitions-of $pattern $partitions))
  (O (+ (do-ji-tv-est-request $pattern $partitions))
     (+ (est-tv-request $pattern $partitions))))

;; =============================================================================
;; 1. Collect Partition Block TV Lists -> avrg-tv-request (s170..s174)
;; =============================================================================
(exec (warmr_surp s170 pro_tv_start)
  (, (partition $pattern $partition)
     (DEF pro_tv_done_fn $dp $dt)
     (DEF pro_tv_step_fn $sp $st))
  (O (+ (pro-tv-acc $pattern $partition $partition ()))
     (+ (exec (warmr_surp s171 pro_tv_done) $dp $dt))
     (+ (exec (warmr_surp s172 pro_tv_step) $sp $st))))

(DEF pro_tv_done_fn
  (, (pro-tv-acc $pattern $partition () $tv_list))
  (O (- (pro-tv-acc $pattern $partition () $tv_list))
     (+ (pro-tv-request $pattern $partition $tv_list))
     (+ (avrg-tv-request $tv_list))))

(DEF pro_tv_step_fn
  (, (pro-tv-acc $pattern $partition $rem $tv_list)
     (DEF pro_tv_resolve_fn $rp $rt))
  (O (pure (pro-tv-cur $pattern $partition $rem $blk) $blk (car-atom (' $rem)))
     (pure (pro-tv-rest $pattern $partition $rem $rest) $rest (cdr-atom (' $rem)))
     (- (pro-tv-acc $pattern $partition $rem $tv_list))
     (+ (pro-tv-pend $pattern $partition $rem $tv_list))
     (+ (exec (warmr_surp s173 pro_tv_resolve) $rp $rt))))

(DEF pro_tv_resolve_fn
  (, (pro-tv-pend $pattern $partition $rem $tv_list)
     (pro-tv-cur $pattern $partition $rem $blk)
     (pro-tv-rest $pattern $partition $rem $rest)
     (block-tv-of $pattern $partition $blk $tv)
     (DEF pro_tv_done_fn $dp $dt)
     (DEF pro_tv_step_fn $sp $st))
  (O (pure (pro-tv-acc $pattern $partition $rest $new_list) $new_list
       (append (' ($tv_list ($tv)))))
     (- (pro-tv-pend $pattern $partition $rem $tv_list))
     (- (pro-tv-cur $pattern $partition $rem $blk))
     (- (pro-tv-rest $pattern $partition $rem $rest))
     (+ (exec (warmr_surp s171 pro_tv_done) $dp $dt))
     (+ (exec (warmr_surp s172 pro_tv_step) $sp $st))))

;; =============================================================================
;; 2. Reusable TV -> Beta Moments & Mixture Average Engine (Pass 1 @ s176..s192)
;; =============================================================================
(exec (warmr_surp s176 avrg_tv_pass1_boot)
  (, (avrg-tv-request $tv_list)
     (DEF avrg_tv_run_fn $rp $rt))
  (O (+ (exec (warmr_surp s177 avrg_tv_pass1_run) $rp $rt))))

(DEF avrg_tv_run_fn
  (, (avrg-tv-request $tv_list)
     (DEF tv_beta_conf_req_fn $bcp $bct)
     (DEF tv_beta_compute_fn $bkp $bkt)
     (DEF avrg_expand_step_fn $esp $est)
     (DEF avrg_mean_step_fn $msp $mst))
  (O (+ (avrg-tv-len-pend $tv_list))
     (+ (avrg-copy-list $tv_list $tv_list))
     (pure (avrg-tv-count-of $tv_list $cnt) $cnt (size-atom (' $tv_list)))
     (+ (exec (warmr_surp s178 avrg_expand_step) $esp $est))
     (+ (exec (warmr_surp s179 tv_beta_conf_req) $bcp $bct))
     (+ (exec (warmr_surp s180 tv_beta_compute) $bkp $bkt))
     (+ (exec (warmr_surp s184 avrg_mean_init)
          (, (avrg-tv-request $tl)
             (avrg-tv-count-of $tl $c))
          (O (+ (avrg-mean-acc $tl $tl 0.0))
             (+ (exec (warmr_surp s185 avrg_mean_step) $msp $mst)))))))

(DEF avrg_expand_step_fn
  (, (avrg-copy-list $tv_list $rem)
     (DEF avrg_expand_step_fn $esp $est))
  (O (pure (tv-beta-request $tv) $tv (car-atom (' $rem)))
     (pure (avrg-copy-list $tv_list $rest) $rest (cdr-atom (' $rem)))
     (- (avrg-copy-list $tv_list $rem))
     (+ (exec (warmr_surp s178 avrg_expand_step) $esp $est))))

(DEF tv_beta_conf_req_fn
  (, (tv-beta-request ($tag $s $c))
     (tv-default-k $dk)
     (tv-confidence-max $cmax))
  (O (pure (confidence-count-of $c $cnt) $cnt
       (f64_to_string
         (div_f64
           (product_f64 (f64_from_string $dk) (min_f64 (f64_from_string $c) (f64_from_string $cmax)))
           (sub_f64 (f64_from_string 1.0) (min_f64 (f64_from_string $c) (f64_from_string $cmax))))))))

(DEF tv_beta_compute_fn
  (, (tv-beta-request ($tag $s $c))
     (confidence-count-of $c $cnt)
     (tv-prior-alpha $pa)
     (tv-prior-beta $pb)
     (DEF tv_beta_moments_fn $mp $mt))
  (O (pure (tv-beta-alpha ($tag $s $c) $alpha) $alpha
       (f64_to_string
         (sum_f64 (f64_from_string $pa) (product_f64 (f64_from_string $s) (f64_from_string $cnt)))))
     (pure (tv-beta-beta ($tag $s $c) $beta) $beta
       (f64_to_string
         (sum_f64 (f64_from_string $pb)
           (sub_f64 (f64_from_string $cnt) (product_f64 (f64_from_string $s) (f64_from_string $cnt))))))
     (+ (exec (warmr_surp s181 tv_beta_moments) $mp $mt))))

(DEF tv_beta_moments_fn
  (, (tv-beta-alpha $tv $a)
     (tv-beta-beta $tv $b))
  (O (pure (tv-beta-mean $tv $m) $m
       (f64_to_string
         (div_f64 (f64_from_string $a) (sum_f64 (f64_from_string $a) (f64_from_string $b)))))
     (pure (tv-beta-variance $tv $v) $v
       (f64_to_string
         (div_f64
           (product_f64 (f64_from_string $a) (f64_from_string $b))
           (product_f64
             (product_f64
               (sum_f64 (f64_from_string $a) (f64_from_string $b))
               (sum_f64 (f64_from_string $a) (f64_from_string $b)))
             (sum_f64
               (sum_f64 (f64_from_string $a) (f64_from_string $b))
               (f64_from_string 1.0))))))))

(exec (warmr_surp s182 tv_beta_assemble)
  (, (tv-beta-mean $tv $m)
     (tv-beta-variance $tv $v))
  (O (+ (tv-beta-of $tv (Beta (mean $m) (variance $v))))))

;; Allow late beta requests (Pass 2) to reuse the exact same tv-beta logic
(exec (warmr_surp s204 tv_beta_pass2_boot)
  (, (tv-beta-request $tv)
     (DEF tv_beta_conf_req_fn $bcp $bct)
     (DEF tv_beta_compute_fn $bkp $bkt))
  (O (+ (exec (warmr_surp s205 tv_beta_conf_req) $bcp $bct))
     (+ (exec (warmr_surp s206 tv_beta_compute) $bkp $bkt))))

(exec (warmr_surp s208 tv_beta_moments_late_boot)
  (, (tv-beta-alpha $tv $a)
     (tv-beta-beta $tv $b)
     (DEF tv_beta_moments_fn $mp $mt))
  (O (+ (exec (warmr_surp s209 tv_beta_moments) $mp $mt))))

(exec (warmr_surp s210 tv_beta_assemble_late)
  (, (tv-beta-mean $tv $m)
     (tv-beta-variance $tv $v))
  (O (+ (tv-beta-of $tv (Beta (mean $m) (variance $v))))))

;; Average TV walker (mean -> variance -> mk_stv)
(DEF avrg_mean_step_fn
  (, (avrg-mean-acc $tl $rem $sum)
     (DEF avrg_mean_done_fn $mdp $mdt)
     (DEF avrg_mean_next_fn $mnp $mnt))
  (O (+ (exec (warmr_surp s185 avrg_mean_done) $mdp $mdt))
     (+ (exec (warmr_surp s186 avrg_mean_next) $mnp $mnt))))

(DEF avrg_mean_done_fn
  (, (avrg-mean-acc $tl () $sum)
     (avrg-tv-count-of $tl $cnt)
     (DEF avrg_var_step_fn $vsp $vst))
  (O (- (avrg-mean-acc $tl () $sum))
     (pure (avrg-tv-mean-of $tl $mean) $mean
       (f64_to_string (div_f64 (f64_from_string $sum) (f64_from_string $cnt))))
     (+ (exec (warmr_surp s187 avrg_var_init)
          (, (avrg-tv-mean-of $tll $mm))
          (O (+ (avrg-var-acc $tll $tll $mm 0.0))
             (+ (exec (warmr_surp s188 avrg_var_step) $vsp $vst)))))))

(DEF avrg_mean_next_fn
  (, (avrg-mean-acc $tl $rem $sum)
     (DEF avrg_mean_resolve_fn $mrp $mrt))
  (O (pure (avrg-mean-cur $tl $rem $tv) $tv (car-atom (' $rem)))
     (pure (avrg-mean-rest $tl $rem $rest) $rest (cdr-atom (' $rem)))
     (- (avrg-mean-acc $tl $rem $sum))
     (+ (avrg-mean-pend $tl $rem $sum))
     (+ (exec (warmr_surp s186 avrg_mean_resolve) $mrp $mrt))))

(DEF avrg_mean_resolve_fn
  (, (avrg-mean-pend $tl $rem $sum)
     (avrg-mean-cur $tl $rem $tv)
     (avrg-mean-rest $tl $rem $rest)
     (tv-beta-of $tv (Beta (mean $tm) (variance $tvv)))
     (DEF avrg_mean_done_fn $mdp $mdt)
     (DEF avrg_mean_next_fn $mnp $mnt))
  (O (pure (avrg-mean-acc $tl $rest $ns) $ns
       (f64_to_string (sum_f64 (f64_from_string $sum) (f64_from_string $tm))))
     (- (avrg-mean-pend $tl $rem $sum))
     (- (avrg-mean-cur $tl $rem $tv))
     (- (avrg-mean-rest $tl $rem $rest))
     (+ (exec (warmr_surp s185 avrg_mean_done) $mdp $mdt))
     (+ (exec (warmr_surp s186 avrg_mean_next) $mnp $mnt))))

(DEF avrg_var_step_fn
  (, (avrg-var-acc $tl $rem $mean $sum)
     (DEF avrg_var_done_fn $vdp $vdt)
     (DEF avrg_var_next_fn $vnp $vnt))
  (O (+ (exec (warmr_surp s188 avrg_var_done) $vdp $vdt))
     (+ (exec (warmr_surp s189 avrg_var_next) $vnp $vnt))))

(DEF avrg_var_done_fn
  (, (avrg-var-acc $tl () $mean $sum)
     (avrg-tv-count-of $tl $cnt))
  (O (- (avrg-var-acc $tl () $mean $sum))
     (pure (avrg-tv-variance-of $tl $mean $var) $var
       (f64_to_string (div_f64 (f64_from_string $sum) (f64_from_string $cnt))))
     (pure (mk-stv-request $mean $var) $var
       (f64_to_string (div_f64 (f64_from_string $sum) (f64_from_string $cnt))))))

(DEF avrg_var_next_fn
  (, (avrg-var-acc $tl $rem $mean $sum)
     (DEF avrg_var_resolve_fn $vrp $vrt))
  (O (pure (avrg-var-cur $tl $rem $tv) $tv (car-atom (' $rem)))
     (pure (avrg-var-rest $tl $rem $rest) $rest (cdr-atom (' $rem)))
     (- (avrg-var-acc $tl $rem $mean $sum))
     (+ (avrg-var-pend $tl $rem $mean $sum))
     (+ (exec (warmr_surp s189 avrg_var_resolve) $vrp $vrt))))

(DEF avrg_var_resolve_fn
  (, (avrg-var-pend $tl $rem $mean $sum)
     (avrg-var-cur $tl $rem $tv)
     (avrg-var-rest $tl $rem $rest)
     (tv-beta-of $tv (Beta (mean $tm) (variance $tvv)))
     (DEF avrg_var_done_fn $vdp $vdt)
     (DEF avrg_var_next_fn $vnp $vnt))
  (O (pure (avrg-var-acc $tl $rest $mean $ns) $ns
       (f64_to_string
         (sum_f64
           (f64_from_string $sum)
           (sum_f64
             (f64_from_string $tvv)
             (product_f64
               (sub_f64 (f64_from_string $tm) (f64_from_string $mean))
               (sub_f64 (f64_from_string $tm) (f64_from_string $mean)))))))
     (- (avrg-var-pend $tl $rem $mean $sum))
     (- (avrg-var-cur $tl $rem $tv))
     (- (avrg-var-rest $tl $rem $rest))
     (+ (exec (warmr_surp s188 avrg_var_done) $vdp $vdt))
     (+ (exec (warmr_surp s189 avrg_var_next) $vnp $vnt))))

;; =============================================================================
;; 3. Reconstruct STV from (mean, variance) via mk_stv (s190..s192, s222..s225)
;; =============================================================================
(exec (warmr_surp s190 mk_stv_check_var)
  (, (mk-stv-request $mean $variance))
  (O (pure (mk-stv-var-pos? $mean $variance $ok) $ok
       (gt_f64 (f64_from_string $variance) (f64_from_string 0.0)))))

(exec (warmr_surp s191 mk_stv_zero_var_fallback)
  (, (mk-stv-var-pos? $mean $variance false)
     (tv-confidence-max $cmax))
  (O (+ (mk-stv-of $mean $variance (STV $mean $cmax)))))

(exec (warmr_surp s191 mk_stv_alpha_beta)
  (, (mk-stv-var-pos? $mean $variance true))
  (O (pure (mk-stv-alpha $mean $variance $alpha) $alpha
       (f64_to_string
         (product_f64
           (f64_from_string $mean)
           (sub_f64
             (div_f64
               (product_f64 (f64_from_string $mean) (sub_f64 (f64_from_string 1.0) (f64_from_string $mean)))
               (f64_from_string $variance))
             (f64_from_string 1.0)))))
     (pure (mk-stv-beta $mean $variance $beta) $beta
       (f64_to_string
         (product_f64
           (sub_f64 (f64_from_string 1.0) (f64_from_string $mean))
           (sub_f64
             (div_f64
               (product_f64 (f64_from_string $mean) (sub_f64 (f64_from_string 1.0) (f64_from_string $mean)))
               (f64_from_string $variance))
             (f64_from_string 1.0)))))))

(exec (warmr_surp s192 mk_stv_conf_and_mode)
  (, (mk-stv-alpha $mean $variance $alpha)
     (mk-stv-beta $mean $variance $beta)
     (tv-prior-alpha $pa)
     (tv-prior-beta $pb)
     (tv-default-k $dk))
  (O (pure (mk-stv-confidence $mean $variance $conf) $conf
       (f64_to_string
         (div_f64
           (max_f64 (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (sum_f64 (f64_from_string $pa) (f64_from_string $pb))) (f64_from_string 0.1))
           (sum_f64
             (max_f64 (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (sum_f64 (f64_from_string $pa) (f64_from_string $pb))) (f64_from_string 0.1))
             (f64_from_string $dk)))))
     (pure (mk-stv-alpha-gt1 $mean $variance $oa) $oa (gt_f64 (f64_from_string $alpha) (f64_from_string 1.0)))
     (pure (mk-stv-beta-gt1 $mean $variance $ob) $ob (gt_f64 (f64_from_string $beta) (f64_from_string 1.0)))
     (pure (mk-stv-normal-mode $mean $variance $mode) $mode
       (f64_to_string
         (div_f64
           (sub_f64 (f64_from_string $alpha) (f64_from_string 1.0))
           (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (f64_from_string 2.0)))))))

(exec (warmr_surp s193 mk_stv_emit_normal)
  (, (mk-stv-alpha-gt1 $m $v true) (mk-stv-beta-gt1 $m $v true)
     (mk-stv-normal-mode $m $v $mode) (mk-stv-confidence $m $v $c))
  (O (+ (mk-stv-of $m $v (STV $mode $c)))))

(exec (warmr_surp s193 mk_stv_emit_edge_alpha)
  (, (mk-stv-alpha-gt1 $m $v false) (mk-stv-beta-gt1 $m $v true)
     (mk-stv-confidence $m $v $c))
  (O (+ (mk-stv-of $m $v (STV 0 $c)))))

(exec (warmr_surp s193 mk_stv_emit_edge_beta)
  (, (mk-stv-alpha-gt1 $m $v true) (mk-stv-beta-gt1 $m $v false)
     (mk-stv-confidence $m $v $c))
  (O (+ (mk-stv-of $m $v (STV 1 $c)))))

(exec (warmr_surp s193 mk_stv_emit_edge_both)
  (, (mk-stv-alpha-gt1 $m $v false) (mk-stv-beta-gt1 $m $v false)
     (mk-stv-confidence $m $v $c))
  (O (+ (mk-stv-of $m $v (STV $m $c)))))

(exec (warmr_surp s194 avrg_tv_assemble)
  (, (avrg-tv-variance-of $tl $m $v)
     (mk-stv-of $m $v $stv))
  (O (+ (avrg-tv-of $tl $stv))))

(exec (warmr_surp s195 pro_tv_assemble)
  (, (pro-tv-request $pattern $partition $tl)
     (avrg-tv-of $tl $stv))
  (O (+ (pro-tv-wout-joint-of $pattern $partition $stv))))

;; =============================================================================
;; 4. Joint-Independence Partition TV & Final est-tv (s196..s240)
;; =============================================================================
(exec (warmr_surp s196 ji_tv_est)
  (, (pro-tv-wout-joint-of $pattern $partition (STV $s $c))
     (eq-prob-of $pattern $partition $eq_p))
  (O (pure (ji-tv-est-s $pattern $partition $os) $os
       (f64_to_string (product_f64 (f64_from_string $s) (f64_from_string $eq_p))))
     (pure (ji-tv-est-c $pattern $partition $oc) $oc
       (f64_to_string (product_f64 (f64_from_string $c) (f64_from_string 0.1))))))

(exec (warmr_surp s197 ji_tv_est_assemble)
  (, (ji-tv-est-s $p $pt $s)
     (ji-tv-est-c $p $pt $c))
  (O (+ (ji-tv-est-of $p $pt (STV $s $c)))))

(exec (warmr_surp s198 do_ji_tv_start_empty)
  (, (do-ji-tv-est-request $pattern ()))
  (O (+ (do-ji-tv-est-list-of $pattern () ()))
     (+ (do-ji-tv-est-of $pattern () ()))))

(exec (warmr_surp s198 do_ji_tv_start)
  (, (do-ji-tv-est-request $pattern $partitions)
     (DEF do_ji_tv_done_fn $dp $dt)
     (DEF do_ji_tv_step_fn $sp $st))
  (O (+ (do-ji-tv-acc $pattern $partitions $partitions ()))
     (+ (exec (warmr_surp s199 do_ji_tv_done) $dp $dt))
     (+ (exec (warmr_surp s200 do_ji_tv_step) $sp $st))))

(DEF do_ji_tv_done_fn
  (, (do-ji-tv-acc $pattern $partitions () $tv_list))
  (O (- (do-ji-tv-acc $pattern $partitions () $tv_list))
     (+ (do-ji-tv-est-list-of $pattern $partitions $tv_list))
     (+ (avrg-tv-request $tv_list))))

(DEF do_ji_tv_step_fn
  (, (do-ji-tv-acc $pattern $partitions $rem $tv_list)
     (DEF do_ji_tv_resolve_fn $rp $rt))
  (O (pure (do-ji-tv-cur $pattern $partitions $rem $part) $part (car-atom (' $rem)))
     (pure (do-ji-tv-rest $pattern $partitions $rem $rest) $rest (cdr-atom (' $rem)))
     (- (do-ji-tv-acc $pattern $partitions $rem $tv_list))
     (+ (do-ji-tv-pend $pattern $partitions $rem $tv_list))
     (+ (exec (warmr_surp s201 do_ji_tv_resolve) $rp $rt))))

(DEF do_ji_tv_resolve_fn
  (, (do-ji-tv-pend $pattern $partitions $rem $tv_list)
     (do-ji-tv-cur $pattern $partitions $rem $part)
     (do-ji-tv-rest $pattern $partitions $rem $rest)
     (ji-tv-est-of $pattern $part $tv)
     (DEF do_ji_tv_done_fn $dp $dt)
     (DEF do_ji_tv_step_fn $sp $st))
  (O (pure (do-ji-tv-acc $pattern $partitions $rest $new_list) $new_list
       (append (' ($tv_list ($tv)))))
     (- (do-ji-tv-pend $pattern $partitions $rem $tv_list))
     (- (do-ji-tv-cur $pattern $partitions $rem $part))
     (- (do-ji-tv-rest $pattern $partitions $rem $rest))
     (+ (exec (warmr_surp s199 do_ji_tv_done) $dp $dt))
     (+ (exec (warmr_surp s200 do_ji_tv_step) $sp $st))))

;; Pass 2 re-schedules avrg-tv + mk-stv + assemble at s202..s235 after do-ji-tv-est collects its list!
(exec (warmr_surp s202 avrg_tv_pass2_boot)
  (, (do-ji-tv-est-list-of $p $parts $tv_list)
     (avrg-tv-request $tv_list)
     (DEF avrg_expand_step_fn $esp $est)
     (DEF avrg_mean_step_fn $msp $mst))
  (O (+ (avrg-copy-list $tv_list $tv_list))
     (pure (avrg-tv-count-of $tv_list $cnt) $cnt (size-atom (' $tv_list)))
     (+ (exec (warmr_surp s203 avrg_expand_step) $esp $est))
     (+ (exec (warmr_surp s212 avrg_mean_init)
          (, (do-ji-tv-est-list-of $pp $pts $tl)
             (avrg-tv-count-of $tl $c))
          (O (+ (avrg-mean-acc $tl $tl 0.0))
             (+ (exec (warmr_surp s213 avrg_mean_step) $msp $mst)))))))

;; Wait: avrg_mean_step uses s185..s189 inside its own DEF unless parameterized;
;; wait - MORK pops lowest active exec, so spawning s185..s189 AGAIN from s212 runs s185..s189 IMMEDIATELY BEFORE s220!
(exec (warmr_surp s220 mk_stv_late_check)
  (, (mk-stv-request $mean $variance))
  (O (pure (mk-stv-var-pos? $mean $variance $ok) $ok
       (gt_f64 (f64_from_string $variance) (f64_from_string 0.0)))))

(exec (warmr_surp s221 mk_stv_late_zero)
  (, (mk-stv-var-pos? $mean $variance false)
     (tv-confidence-max $cmax))
  (O (+ (mk-stv-of $mean $variance (STV $mean $cmax)))))

(exec (warmr_surp s221 mk_stv_late_ab)
  (, (mk-stv-var-pos? $mean $variance true))
  (O (pure (mk-stv-alpha $mean $variance $alpha) $alpha
       (f64_to_string
         (product_f64
           (f64_from_string $mean)
           (sub_f64
             (div_f64
               (product_f64 (f64_from_string $mean) (sub_f64 (f64_from_string 1.0) (f64_from_string $mean)))
               (f64_from_string $variance))
             (f64_from_string 1.0)))))
     (pure (mk-stv-beta $mean $variance $beta) $beta
       (f64_to_string
         (product_f64
           (sub_f64 (f64_from_string 1.0) (f64_from_string $mean))
           (sub_f64
             (div_f64
               (product_f64 (f64_from_string $mean) (sub_f64 (f64_from_string 1.0) (f64_from_string $mean)))
               (f64_from_string $variance))
             (f64_from_string 1.0)))))))

(exec (warmr_surp s222 mk_stv_late_cm)
  (, (mk-stv-alpha $mean $variance $alpha)
     (mk-stv-beta $mean $variance $beta)
     (tv-prior-alpha $pa)
     (tv-prior-beta $pb)
     (tv-default-k $dk))
  (O (pure (mk-stv-confidence $mean $variance $conf) $conf
       (f64_to_string
         (div_f64
           (max_f64 (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (sum_f64 (f64_from_string $pa) (f64_from_string $pb))) (f64_from_string 0.1))
           (sum_f64
             (max_f64 (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (sum_f64 (f64_from_string $pa) (f64_from_string $pb))) (f64_from_string 0.1))
             (f64_from_string $dk)))))
     (pure (mk-stv-alpha-gt1 $mean $variance $oa) $oa (gt_f64 (f64_from_string $alpha) (f64_from_string 1.0)))
     (pure (mk-stv-beta-gt1 $mean $variance $ob) $ob (gt_f64 (f64_from_string $beta) (f64_from_string 1.0)))
     (pure (mk-stv-normal-mode $mean $variance $mode) $mode
       (f64_to_string
         (div_f64
           (sub_f64 (f64_from_string $alpha) (f64_from_string 1.0))
           (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (f64_from_string 2.0)))))))

(exec (warmr_surp s223 mk_stv_late_emit_normal)
  (, (mk-stv-alpha-gt1 $m $v true) (mk-stv-beta-gt1 $m $v true)
     (mk-stv-normal-mode $m $v $mode) (mk-stv-confidence $m $v $c))
  (O (+ (mk-stv-of $m $v (STV $mode $c)))))

(exec (warmr_surp s223 mk_stv_late_emit_edge_alpha)
  (, (mk-stv-alpha-gt1 $m $v false) (mk-stv-beta-gt1 $m $v true)
     (mk-stv-confidence $m $v $c))
  (O (+ (mk-stv-of $m $v (STV 0 $c)))))

(exec (warmr_surp s223 mk_stv_late_emit_edge_beta)
  (, (mk-stv-alpha-gt1 $m $v true) (mk-stv-beta-gt1 $m $v false)
     (mk-stv-confidence $m $v $c))
  (O (+ (mk-stv-of $m $v (STV 1 $c)))))

(exec (warmr_surp s223 mk_stv_late_emit_edge_both)
  (, (mk-stv-alpha-gt1 $m $v false) (mk-stv-beta-gt1 $m $v false)
     (mk-stv-confidence $m $v $c))
  (O (+ (mk-stv-of $m $v (STV $m $c)))))

(exec (warmr_surp s225 avrg_tv_assemble_late)
  (, (avrg-tv-variance-of $tl $m $v)
     (mk-stv-of $m $v $stv))
  (O (+ (avrg-tv-of $tl $stv))))

(exec (warmr_surp s230 do_ji_tv_final)
  (, (do-ji-tv-est-list-of $pattern $partitions $tv_list)
     (avrg-tv-of $tv_list $stv))
  (O (+ (do-ji-tv-est-of $pattern $partitions $stv))))

(exec (warmr_surp s240 est_tv_final)
  (, (est-tv-request $pattern $partitions)
     (do-ji-tv-est-of $pattern $partitions $stv))
  (O (+ (est-tv-of $pattern $stv))))
