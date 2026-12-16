;; =============================================================================
;; src/surprisingness/surp.metta
;; =============================================================================
;; Purpose:
;;   Unified Surprisingness Dispatcher for WARMR.
;;   Provides separately selectable evaluation methods without silent score
;;   combining:
;;     - isurp
;;     - jsd
;;     - surprisingness-i
;;     - surprisingness-ii
;;     - all (evaluates all 4 methods independently)
;;     - none (frequency-only mode; surprisingness disabled)
;;
;; Inputs:
;;   (SURP_METHOD <method>)  or  (INPUT SURP-MODE <method>)
;;   (SURP_PATTERN <canon_pat> <sup_or_prob>)  or  (INPUT INDEXED-PATTERN ($pat $sup))
;;   (CONJ_SURP_AUTO TRUE) with (conj_frequent_pattern $sz $pat $sup)
;;
;; Outputs:
;;   (surprisingness-of <method> <pattern> <score>)
;;   (unified_surp_result
;;     (method <method>)
;;     (pattern <pattern>)
;;     (support <sup_or_na>)
;;     (expected <expected_desc>)
;;     (actual <actual_desc>)
;;     (score <score_or_Null_or_na>)
;;     (config ...)
;;     (status <status>))
;;
;; Priority Namespace: warmr_surp s001..s004, s915..s940
;; =============================================================================

;; 1. Normalize mode and method activation flags (s001..s004)
(exec (warmr_surp s001 surp_alias_input_mode)
  (, (INPUT SURP-MODE $m))
  (O (+ (SURP_METHOD $m))))

(exec (warmr_surp s001 surp_auto_freq_patterns)
  (, (CONJ_SURP_AUTO TRUE)
     (conj_frequent_pattern $sz $pat $sup))
  (O (+ (SURP_PATTERN $pat $sup))))

(exec (warmr_surp s001 surp_accept_indexed_input)
  (, (INPUT INDEXED-PATTERN ($pat $sup)))
  (O (+ (SURP_PATTERN $pat $sup))))

;; Record active method toggles without merging scores
(exec (warmr_surp s002 surp_activate_single)
  (, (SURP_METHOD $m))
  (O (+ (surp_active_method $m))))

(exec (warmr_surp s002 surp_activate_all)
  (, (SURP_METHOD all))
  (O (+ (surp_active_method isurp))
     (+ (surp_active_method jsd))
     (+ (surp_active_method surprisingness-i))
     (+ (surp_active_method surprisingness-ii))))

(exec (warmr_surp s002 surp_status_none)
  (, (SURP_METHOD none))
  (O (+ (surp_dispatch_status none_disabled))))

;; Dispatch normalized pattern requests to ONLY enabled methods (s003)
(exec (warmr_surp s003 surp_dispatch_isurp)
  (, (surp_active_method isurp)
     (SURP_PATTERN $pat $sup))
  (O (+ (ISURP_PATTERN $pat $sup))))

(exec (warmr_surp s003 surp_dispatch_jsd)
  (, (surp_active_method jsd)
     (SURP_PATTERN $pat $sup))
  (O (+ (ISURP_PATTERN $pat $sup))
     (+ (EMP_TV_PATTERN $pat $sup))))

(exec (warmr_surp s003 surp_dispatch_surp_i)
  (, (surp_active_method surprisingness-i)
     (SURP_PATTERN $pat $sup))
  (O (+ (SURP_I_REQ $pat))))

(exec (warmr_surp s003 surp_dispatch_surp_ii)
  (, (surp_active_method surprisingness-ii)
     (SURP_PATTERN $pat $sup))
  (O (+ (SURP_II_REQ $pat))))

;; Config snapshot helpers (s915..s919)
(exec (warmr_surp s915 surp_cfg_db_default)
  (, (SURP_METHOD $m))
  (O (+ (surp-cfg-db na))
     (+ (surp-cfg-denom na))
     (+ (surp-cfg-norm FALSE))
     (+ (surp-cfg-bins na))))

(exec (warmr_surp s916 surp_cfg_db_override)
  (, (INPUT DB-SIZE $db)
     (surp-cfg-db na))
  (O (- (surp-cfg-db na))
     (+ (surp-cfg-db $db))))

(exec (warmr_surp s916 surp_cfg_denom_override)
  (, (SURP_DENOM $den)
     (surp-cfg-denom na))
  (O (- (surp-cfg-denom na))
     (+ (surp-cfg-denom $den))))

(exec (warmr_surp s916 surp_cfg_norm_override)
  (, (isurp-norm-default TRUE)
     (surp-cfg-norm FALSE))
  (O (- (surp-cfg-norm FALSE))
     (+ (surp-cfg-norm TRUE))))

(exec (warmr_surp s916 surp_cfg_bins_override)
  (, (jsd-default-bins $b)
     (surp-cfg-bins na))
  (O (- (surp-cfg-bins na))
     (+ (surp-cfg-bins $b))))

;; 2. Collect Unified Structured Results (s920..s935)

;; A. ISurp
(exec (warmr_surp s920 surp_collect_isurp)
  (, (surp_active_method isurp)
     (surp_result isurp $pat $sup $emp ($emin $emax) $score)
     (surp-cfg-db $db)
     (surp-cfg-norm $norm))
  (O (+ (surprisingness-of isurp $pat $score))
     (+ (unified_surp_result
          (method isurp)
          (pattern $pat)
          (support $sup)
          (expected ($emin $emax))
          (actual $emp)
          (score $score)
          (config (db_size $db) (norm $norm))
          (status ok)))))

(exec (warmr_surp s921 surp_collect_isurp_skip)
  (, (surp_active_method isurp)
     (surp_status isurp $pat $st)
     (empirical-support $pat $sup)
     (surp-cfg-db $db)
     (surp-cfg-norm $norm))
  (O (+ (unified_surp_result
          (method isurp)
          (pattern $pat)
          (support $sup)
          (expected na)
          (actual na)
          (score na)
          (config (db_size $db) (norm $norm))
          (status $st)))))

;; B. JSD
(exec (warmr_surp s922 surp_collect_jsd)
  (, (surp_active_method jsd)
     (surp_result jsd $pat $sup $emp_tv $est_tv ($div $dist))
     (surp-cfg-db $db)
     (surp-cfg-bins $bins))
  (O (+ (surprisingness-of jsd $pat $dist))
     (+ (unified_surp_result
          (method jsd)
          (pattern $pat)
          (support $sup)
          (expected $est_tv)
          (actual $emp_tv)
          (score $dist)
          (config (db_size $db) (jsd_bins $bins) (divergence $div))
          (status ok)))))

;; C. Surprisingness_I
(exec (warmr_surp s924 surp_collect_surp_i)
  (, (surp_active_method surprisingness-i)
     (surp_result surprisingness-i $pat $ps $exp $score)
     (surp-cfg-denom $den))
  (O (+ (surprisingness-of surprisingness-i $pat $score))
     (+ (unified_surp_result
          (method surprisingness-i)
          (pattern $pat)
          (support $ps)
          (expected $exp)
          (actual $ps)
          (score $score)
          (config (prob_denom $den))
          (status ok)))))

(exec (warmr_surp s925 surp_collect_surp_i_skip)
  (, (surp_active_method surprisingness-i)
     (surp-i-status $pat skipped_single_clause)
     (surp-cfg-denom $den))
  (O (+ (unified_surp_result
          (method surprisingness-i)
          (pattern $pat)
          (support na)
          (expected na)
          (actual na)
          (score na)
          (config (prob_denom $den))
          (status skipped_single_clause)))))

(exec (warmr_surp s925 surp_collect_surp_i_no_part)
  (, (surp_active_method surprisingness-i)
     (surp-i-status $pat no_applicable_partition)
     (surp-cfg-denom $den))
  (O (+ (unified_surp_result
          (method surprisingness-i)
          (pattern $pat)
          (support na)
          (expected na)
          (actual na)
          (score na)
          (config (prob_denom $den))
          (status no_applicable_partition)))))

;; D. Surprisingness_II
(exec (warmr_surp s926 surp_collect_surp_ii)
  (, (surp_active_method surprisingness-ii)
     (surp_result surprisingness-ii $pat $ps $psup $score)
     (surp-ii-status $pat $st))
  (O (+ (surprisingness-of surprisingness-ii $pat $score))
     (+ (unified_surp_result
          (method surprisingness-ii)
          (pattern $pat)
          (support $ps)
          (expected $psup)
          (actual $ps)
          (score $score)
          (config (superpattern_type type2))
          (status $st)))))
