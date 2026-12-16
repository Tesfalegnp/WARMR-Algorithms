;; =============================================================================
;; src/surprisingness/truth-values/empirical-truth.metta
;; =============================================================================
;; Purpose:
;;   Constructs second-order Empirical Truth Values EMPTV(strength, confidence)
;;   for patterns and partition blocks using:
;;     universe_count(X) = DB-SIZE ^ |X|
;;     strength(X)       = support(X) / universe_count(X)
;;     confidence(X)     = 0.1 * (universe_count(X) / (universe_count(X) + 800.0))
;;
;; Works both standalone (with INPUT PATTERN / EMP_TV_PATTERN) and integrated
;; with the ISurp partition/support pipeline.
;;
;; Outputs:
;;   (emp-tv-universe-count $pattern $uc)
;;   (emp-tv-of $pattern (EMPTV $strength $confidence))
;;   (block-tv-of $pattern $partition $block (EMPTV $strength $confidence))
;;
;; Priority Namespace: warmr_surp s140..s158
;; =============================================================================

;; Standalone pattern ingestion fallback (only if isurp.metta didn't emit emp-tv-pattern)
(exec (warmr_surp s140 emp_tv_copy_isurp_pat)
  (, (isurp-pattern $pat $sup))
  (O (+ (emp-tv-input $pat $sup))))

(exec (warmr_surp s140 emp_tv_ingest_canon)
  (, (EMP_TV_PATTERN $pat $sup))
  (O (+ (emp-tv-input $pat $sup))))

(exec (warmr_surp s141 emp_tv_ingest_raw)
  (, (INPUT PATTERN ($raw $sup)))
  (O (pure (emp-tv-idx-raw $sup $iraw) $iraw (vars_to_indices (' $raw)))))

(exec (warmr_surp s142 emp_tv_check_hd)
  (, (emp-tv-idx-raw $sup $iraw))
  (O (- (emp-tv-idx-raw $sup $iraw))
     (pure (emp-tv-raw-hd $iraw $sup $hd) $hd (car-atom (' $iraw)))))

(exec (warmr_surp s143 emp_tv_strip_comma)
  (, (emp-tv-raw-hd $iraw $sup ,))
  (O (- (emp-tv-raw-hd $iraw $sup ,))
     (pure (emp-tv-pat-tmp $sup $pat) $pat (cdr-atom (' $iraw)))))

(exec (warmr_surp s144 emp_tv_keep_noncomma)
  (, (emp-tv-raw-hd $iraw $sup $hd))
  (O (- (emp-tv-raw-hd $iraw $sup $hd))
     (+ (emp-tv-pat-tmp $sup $iraw))))

(exec (warmr_surp s145 emp_tv_emit_standalone)
  (, (emp-tv-pat-tmp $sup $pat))
  (O (- (emp-tv-pat-tmp $sup $pat))
     (+ (emp-tv-input $pat $sup))))

;; Pattern empirical truth value computation (s148..s153)
(exec (warmr_surp s148 emp_tv_pattern_size)
  (, (emp-tv-input $pattern $support))
  (O (pure (emp-tv-pattern-size-of $pattern $size) $size
       (size-atom (' $pattern)))))

(exec (warmr_surp s149 emp_tv_universe)
  (, (INPUT DB-SIZE $db_size)
     (emp-tv-pattern-size-of $pattern $size))
  (O (pure (emp-tv-universe-count $pattern $uc) $uc
       (i64_to_string
         (pow_i64
           (i64_from_string $db_size)
           (i64_from_string $size))))))

(exec (warmr_surp s150 emp_tv_strength)
  (, (emp-tv-input $pattern $support)
     (emp-tv-universe-count $pattern $uc))
  (O (pure (emp-tv-strength-ok? $pattern $ok) $ok
       (gt_f64 (f64_from_string $uc) (f64_from_string 0.0)))
     (pure (emp-tv-strength-raw $pattern $s) $s
       (f64_to_string
         (div_f64
           (f64_from_string $support)
           (f64_from_string $uc))))))

(exec (warmr_surp s151 emp_tv_strength_resolve)
  (, (emp-tv-strength-ok? $pattern true)
     (emp-tv-strength-raw $pattern $s))
  (O (+ (emp-tv-strength-val $pattern $s))))

(exec (warmr_surp s151 emp_tv_strength_zero_guard)
  (, (emp-tv-strength-ok? $pattern false))
  (O (+ (emp-tv-strength-val $pattern 0.0))))

(exec (warmr_surp s152 emp_tv_final)
  (, (emp-tv-strength-val $pattern $strength)
     (emp-tv-universe-count $pattern $uc))
  (O (pure (emp-tv-of $pattern (EMPTV $strength $confidence)) $confidence
       (f64_to_string
         (product_f64
           (f64_from_string 0.1)
           (div_f64
             (f64_from_string $uc)
             (sum_f64
               (f64_from_string $uc)
               (f64_from_string 800.0))))))))

;; Block-level empirical truth values for every partition block (s154..s158)
(exec (warmr_surp s154 block_tv_universe)
  (, (INPUT DB-SIZE $db_size)
     (block-support $pattern $partition $block $support))
  (O (pure (block-tv-universe-count $pattern $partition $block $uc) $uc
       (i64_to_string
         (pow_i64
           (i64_from_string $db_size)
           (i64_from_string (size-atom (' $block))))))))

(exec (warmr_surp s155 block_tv_strength)
  (, (block-support $pattern $partition $block $support)
     (block-tv-universe-count $pattern $partition $block $uc))
  (O (pure (block-tv-strength-of $pattern $partition $block $strength) $strength
       (f64_to_string
         (div_f64
           (f64_from_string $support)
           (f64_from_string $uc))))))

(exec (warmr_surp s156 block_tv_confidence)
  (, (block-tv-universe-count $pattern $partition $block $uc))
  (O (pure (block-tv-confidence-of $pattern $partition $block $confidence) $confidence
       (f64_to_string
         (product_f64
           (f64_from_string 0.1)
           (div_f64
             (f64_from_string $uc)
             (sum_f64
               (f64_from_string $uc)
               (f64_from_string 800.0))))))))

(exec (warmr_surp s157 block_tv_assemble)
  (, (block-tv-strength-of $pattern $partition $block $strength)
     (block-tv-confidence-of $pattern $partition $block $confidence))
  (O (+ (block-tv-of $pattern $partition $block (EMPTV $strength $confidence)))))
