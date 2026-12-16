;; =============================================================================
;; src/evaluation/metrics.metta
;; =============================================================================
;; Purpose:
;;   Post-search evaluation summary metrics across WARMR candidate generation,
;;   conjunction expansion, support caching, and surprisingness scoring.
;;
;; Outputs:
;;   (eval_metric total_candidates <n>)
;;   (eval_metric pruned_candidates <n>)
;;   (eval_metric frequent_warmr_count <n>)
;;   (eval_metric frequent_conj_count <n>)
;;   (eval_metric surp_eval_count <n>)
;;
;; Priority Namespace: warmr_z_eval e010..e040
;; =============================================================================

(exec (warmr_z_eval e010 metrics_init)
  (, (INPUT MIN_SUPPORT $m))
  (O (+ (metrics_pend_cand))
     (+ (metrics_pend_pruned))
     (+ (metrics_pend_warmr_freq))
     (+ (metrics_pend_conj_freq))
     (+ (metrics_pend_surp))))

(exec (warmr_z_eval e012 metrics_count_cand)
  (, (metrics_pend_cand)
     (candidate $cid $len $body $types $parent))
  (O (count (eval_metric total_candidates $n) $n $cid)
     (- (metrics_pend_cand))))

(exec (warmr_z_eval e014 metrics_zero_cand)
  (, (metrics_pend_cand))
  (O (+ (eval_metric total_candidates 0))
     (- (metrics_pend_cand))))

(exec (warmr_z_eval e012 metrics_count_pruned)
  (, (metrics_pend_pruned)
     (candidate_pruned $cid $reason))
  (O (count (eval_metric pruned_candidates $n) $n $cid)
     (- (metrics_pend_pruned))))

(exec (warmr_z_eval e014 metrics_zero_pruned)
  (, (metrics_pend_pruned))
  (O (+ (eval_metric pruned_candidates 0))
     (- (metrics_pend_pruned))))

(exec (warmr_z_eval e012 metrics_count_warmr_freq)
  (, (metrics_pend_warmr_freq)
     (candidate_frequent $cid $cnt))
  (O (count (eval_metric frequent_warmr_count $n) $n $cid)
     (- (metrics_pend_warmr_freq))))

(exec (warmr_z_eval e014 metrics_zero_warmr_freq)
  (, (metrics_pend_warmr_freq))
  (O (+ (eval_metric frequent_warmr_count 0))
     (- (metrics_pend_warmr_freq))))

(exec (warmr_z_eval e012 metrics_count_conj_freq)
  (, (metrics_pend_conj_freq)
     (conj_frequent_pattern $sz $pat $sup))
  (O (count (eval_metric frequent_conj_count $n) $n ($sz $pat))
     (- (metrics_pend_conj_freq))))

(exec (warmr_z_eval e014 metrics_zero_conj_freq)
  (, (metrics_pend_conj_freq))
  (O (+ (eval_metric frequent_conj_count 0))
     (- (metrics_pend_conj_freq))))

(exec (warmr_z_eval e008 metrics_collect_surp_c1)
  (, (unified_surp_result (method $m) (pattern $pat) (support $sup) (expected $e) (actual $a) (score $s) (config $c1) (status $st)))
  (O (+ (metrics_surp_row $m $pat))))

(exec (warmr_z_eval e008 metrics_collect_surp_c2)
  (, (unified_surp_result (method $m) (pattern $pat) (support $sup) (expected $e) (actual $a) (score $s) (config $c1 $c2) (status $st)))
  (O (+ (metrics_surp_row $m $pat))))

(exec (warmr_z_eval e008 metrics_collect_surp_c3)
  (, (unified_surp_result (method $m) (pattern $pat) (support $sup) (expected $e) (actual $a) (score $s) (config $c1 $c2 $c3) (status $st)))
  (O (+ (metrics_surp_row $m $pat))))

(exec (warmr_z_eval e012 metrics_count_surp)
  (, (metrics_pend_surp)
     (metrics_surp_row $m $pat))
  (O (count (eval_metric surp_eval_count $n) $n ($m $pat))
     (- (metrics_pend_surp))))

(exec (warmr_z_eval e014 metrics_zero_surp)
  (, (metrics_pend_surp))
  (O (+ (eval_metric surp_eval_count 0))
     (- (metrics_pend_surp))))
