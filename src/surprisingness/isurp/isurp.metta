;; =============================================================================
;; src/surprisingness/isurp/isurp.metta
;; =============================================================================
;; Purpose:
;;   Entry point and final interval-distance scoring for Independence-Based
;;   Surprisingness (ISurp) in WARMR.
;;
;; Inputs Supported:
;;   - MM2 format: (INPUT PATTERN ((, <clauses>...) <support>))
;;   - Raw tuple:  (INPUT PATTERN ((<clauses>...) <support>))
;;   - WARMR canonical: (ISURP_PATTERN <canon_conjunct> <support>)
;;   - DB size:    (INPUT DB-SIZE <N>)
;;   - Norm mode:  (INPUT NORMALIZATION TRUE | FALSE)  [default: FALSE]
;;   - Auto supp:  support = AUTO (computes complete_match support dynamically)
;;
;; Outputs:
;;   (indexed-pattern $canon_pat)
;;   (isurp-of $canon_pat $score)
;;   (surp_result isurp $canon_pat $support $emp_prob ($emin $emax) $score)
;;
;; Priority Namespace: warmr_surp s005..s020, s120..s132
;; =============================================================================

;; Default normalization = FALSE if caller omitted INPUT NORMALIZATION
(exec (warmr_surp s005 isurp_default_norm_init)
  (, (INPUT DB-SIZE $n))
  (O (+ (isurp-norm-default FALSE))))

(exec (warmr_surp s006 isurp_override_norm_default)
  (, (INPUT NORMALIZATION TRUE)
     (isurp-norm-default FALSE))
  (O (- (isurp-norm-default FALSE))
     (+ (isurp-norm-default TRUE))))

;; Ingest MM2 INPUT PATTERN: index FIRST (do not store raw $raw with unbound De Bruijn vars!)
(exec (warmr_surp s010 isurp_ingest_input_pattern)
  (, (INPUT PATTERN ($raw $sup)))
  (O (pure (isurp-idx-raw $sup $iraw) $iraw (vars_to_indices (' $raw)))))

(exec (warmr_surp s011 isurp_check_raw_hd)
  (, (isurp-idx-raw $sup $iraw))
  (O (- (isurp-idx-raw $sup $iraw))
     (pure (isurp-raw-hd $iraw $sup $hd) $hd (car-atom (' $iraw)))))

(exec (warmr_surp s012 isurp_strip_comma)
  (, (isurp-raw-hd $iraw $sup ,))
  (O (- (isurp-raw-hd $iraw $sup ,))
     (pure (isurp-indexed-tmp $sup $pat) $pat (cdr-atom (' $iraw)))))

(exec (warmr_surp s013 isurp_keep_noncomma_clauses)
  (, (isurp-raw-hd $iraw $sup $hd))
  (O (- (isurp-raw-hd $iraw $sup $hd))
     (+ (isurp-indexed-tmp $sup $iraw))))

(exec (warmr_surp s015 isurp_emit_indexed)
  (, (isurp-indexed-tmp $sup $pat))
  (O (- (isurp-indexed-tmp $sup $pat))
     (+ (indexed-pattern $pat))
     (+ (empirical-support $pat $sup))
     (+ (isurp-pattern $pat $sup))))

;; Ingest already-indexed WARMR ISURP_PATTERN
(exec (warmr_surp s014 isurp_ingest_canon_pattern)
  (, (ISURP_PATTERN $pat $sup))
  (O (+ (indexed-pattern $pat))
     (+ (empirical-support $pat $sup))
     (+ (isurp-pattern $pat $sup))))

;; Wait: support s014 AUTO resolution if $sup was AUTO (emp-prob waits at s110)
;; s048 updates (empirical-support $pat $sup), so sync (isurp-pattern $pat AUTO) at s108!
(exec (warmr_surp s108 isurp_sync_auto_support)
  (, (isurp-pattern $pat AUTO)
     (empirical-support $pat $real_sup))
  (O (- (isurp-pattern $pat AUTO))
     (+ (isurp-pattern $pat $real_sup))))

;; -----------------------------------------------------------------------------
;; Interval Distance & Normalization (s120..s132)
;; -----------------------------------------------------------------------------
(exec (warmr_surp s120 isurp_compare_interval)
  (, (emp-prob-pbs-of $pattern $emp)
     (ji-prob-est-interval-of $pattern $parts $emin $emax))
  (O (pure (isurp-above? $pattern $emin $emax $emp $above) $above
       (gt_f64 (f64_from_string $emp) (f64_from_string $emax)))
     (pure (isurp-below? $pattern $emin $emax $emp $below) $below
       (lt_f64 (f64_from_string $emp) (f64_from_string $emin)))))

(exec (warmr_surp s122 isurp_distance_above)
  (, (isurp-above? $pattern $emin $emax $emp true))
  (O (pure (isurp-new-dst-of $pattern $dst) $dst
       (f64_to_string (sub_f64 (f64_from_string $emp) (f64_from_string $emax))))))

(exec (warmr_surp s122 isurp_distance_below)
  (, (isurp-below? $pattern $emin $emax $emp true))
  (O (pure (isurp-new-dst-of $pattern $dst) $dst
       (f64_to_string (sub_f64 (f64_from_string $emin) (f64_from_string $emp))))))

(exec (warmr_surp s122 isurp_distance_inside)
  (, (isurp-above? $pattern $emin $emax $emp false)
     (isurp-below? $pattern $emin $emax $emp false))
  (O (+ (isurp-new-dst-of $pattern 0.0))))

;; Raw distance (NORMALIZATION FALSE)
(exec (warmr_surp s126 isurp_raw_final)
  (, (isurp-norm-default FALSE)
     (isurp-new-dst-of $pattern $dst))
  (O (pure (isurp-of $pattern $val) $val (min-atom (' ($dst 1.0))))))

;; Normalized distance (NORMALIZATION TRUE)
(exec (warmr_surp s126 isurp_norm_denom)
  (, (isurp-norm-default TRUE)
     (isurp-new-dst-of $pattern $dst)
     (emp-prob-pbs-of $pattern $emp)
     (ji-prob-est-interval-of $pattern $parts $emin $emax))
  (O (pure (isurp-norm-denom $pattern $dst $denom) $denom
       (max-atom (' ($emax $emp))))))

(exec (warmr_surp s127 isurp_norm_check_zero)
  (, (isurp-norm-denom $pattern $dst $denom))
  (O (pure (isurp-denom-pos? $pattern $ok) $ok
       (gt_f64 (f64_from_string $denom) (f64_from_string 0.0)))))

(exec (warmr_surp s128 isurp_norm_zero_denom)
  (, (isurp-norm-denom $pattern $dst $denom)
     (isurp-denom-pos? $pattern false))
  (O (+ (isurp-of $pattern 0.0))))

(exec (warmr_surp s128 isurp_norm_compute)
  (, (isurp-norm-denom $pattern $dst $denom)
     (isurp-denom-pos? $pattern true))
  (O (pure (isurp-norm-cand $pattern $cand) $cand
       (f64_to_string (div_f64 (f64_from_string $dst) (f64_from_string $denom))))))

(exec (warmr_surp s129 isurp_norm_final)
  (, (isurp-norm-cand $pattern $cand))
  (O (pure (isurp-of $pattern $val) $val (min-atom (' ($cand 1.0))))))

;; Unified WARMR result emission (s130)
(exec (warmr_surp s130 isurp_emit_warmr_result)
  (, (isurp-of $pattern $score)
     (isurp-pattern $pattern $sup)
     (emp-prob-pbs-of $pattern $emp)
     (ji-prob-est-interval-of $pattern $parts $emin $emax))
  (O (+ (surp_result isurp $pattern $sup $emp ($emin $emax) $score))))
