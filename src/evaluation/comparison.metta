;; =============================================================================
;; src/evaluation/comparison.metta
;; =============================================================================
;; Purpose:
;;   Shared Semantics & Cross-System Comparison Harness for WARMR and
;;   Pattern-miner-mm2.
;;
;; Capabilities:
;;   1. Pattern normalization from either comma-conjunction (, c1 c2 ...)
;;      or indexed clause list ((p1 ...) (p2 ...)) into canonical indexed form.
;;   2. Key-domain counting for arbitrary key atoms (e.g., (positive_example (var 0))
;;      or (Parent (var 0) (var 1))).
;;   3. Dual support calculation kept strictly separated:
;;      - complete_match_count: total homomorphic variable substitutions theta
;;        satisfying the body conjunction (equivalent to MM2 count-fast).
;;      - distinct_key_support: distinct key bindings satisfying the body
;;        extended with the key atom (WARMR relational key-projected support).
;;   4. Exact rational relative support + f64 ratio (guarded for N_key = 0).
;;   5. Optional witness tracing for small hand-verifiable datasets:
;;      (TRACK_WITNESSES TRUE) emits (complete_substitution $qid $tuple) and
;;      (distinct_key_binding $qid $k).
;;
;; Priority Convention (eval 100..299):
;;   100..119: Key domain sizing
;;   120..149: Pattern normalization
;;   150..189: Dynamic dual evaluation (complete matches + distinct keys)
;;   190..219: Witness counting, fallbacks, relative support, cleanup
;;   220..249: Comparison record emission
;; =============================================================================

;; -----------------------------------------------------------------------------
;; STAGE 100–115: Arbitrary Key-Domain Counting
;; -----------------------------------------------------------------------------
;; Request: (define_key_spec <key_id> <key_atom> <key_term>)
;; Example: (define_key_spec pk_person (positive_example (var 0)) (var 0))
;; Example: (define_key_spec pk_parent (Parent (var 0) (var 1)) (pair (var 0) (var 1)))

(exec (eval 100 init_key_domain_count)
  (, (define_key_spec $key_id $key_atom $key_term))
  (O (+ (key_domain_pending $key_id))
     (pure (key_domain_query $key_id $kexec) $kexec
       (indices_to_vars (' (exec (eval 105 collect_key_domain) (, $key_atom) (O (+ (key_domain_member $key_id $key_term)))))))))

(exec (eval 102 spawn_key_domain_collector)
  (, (key_domain_query $key_id $kexec))
  (O (+ $kexec)
     (- (key_domain_query $key_id $kexec))))

(exec (eval 110 count_key_domain_members)
  (, (key_domain_pending $key_id)
     (key_domain_member $key_id $member))
  (O (count (key_domain_size $key_id $tot) $tot $member)
     (- (key_domain_pending $key_id))))

(exec (eval 112 empty_key_domain_fallback)
  (, (key_domain_pending $key_id))
  (O (+ (key_domain_size $key_id 0))
     (- (key_domain_pending $key_id))))

;; -----------------------------------------------------------------------------
;; STAGE 120–139: Shared Pattern Normalization
;; -----------------------------------------------------------------------------
;; Request: (normalize_shared_pattern <pid> <raw_pattern>)
;; Accepts either (, c1 c2 ...) or (c1 c2 ...), converts to indexed vars,
;; sorts literals, deduplicates via unique-atom, and re-indexes left-to-right.
;; Emits: (normalized_shared_pattern <pid> <canon_body> <length>)

(exec (eval 120 unpack_comma_pattern)
  (, (normalize_shared_pattern $pid $raw))
  (O (pure (norm_indexed_raw $pid $idx) $idx (vars_to_indices (' $raw)))
     (- (normalize_shared_pattern $pid $raw))))

(exec (eval 122 inspect_comma_head)
  (, (norm_indexed_raw $pid $idx))
  (O (pure (norm_head $pid $h) $h (car-atom (' $idx)))
     (+ (norm_raw_hold $pid $idx))
     (- (norm_indexed_raw $pid $idx))))

(exec (eval 123 take_comma_tail)
  (, (norm_head $pid ,)
     (norm_raw_hold $pid $idx))
  (O (pure (norm_list_ready $pid $lst) $lst (cdr-atom (' $idx)))
     (- (norm_head $pid ,))
     (- (norm_raw_hold $pid $idx))))

(exec (eval 124 keep_list_pattern)
  (, (norm_head $pid $h)
     (norm_raw_hold $pid $idx))
  (O (+ (norm_list_ready $pid $idx))
     (- (norm_head $pid $h))
     (- (norm_raw_hold $pid $idx))))

(exec (eval 126 sort_shared_pattern)
  (, (norm_list_ready $pid $lst))
  (O (pure (norm_sorted $pid $sorted) $sorted (sort-atom (' $lst)))
     (- (norm_list_ready $pid $lst))))

(exec (eval 128 dedup_shared_pattern)
  (, (norm_sorted $pid $sorted))
  (O (pure (norm_deduped $pid $uniq) $uniq (unique-atom (' $sorted)))
     (- (norm_sorted $pid $sorted))))

(exec (eval 130 vars_shared_pattern)
  (, (norm_deduped $pid $uniq))
  (O (pure (norm_as_vars $pid $as_vars) $as_vars (indices_to_vars (' $uniq)))
     (pure (norm_len $pid $len) $len (size-atom (' $uniq)))
     (- (norm_deduped $pid $uniq))))

(exec (eval 132 finish_shared_pattern)
  (, (norm_as_vars $pid $as_vars)
     (norm_len $pid $len))
  (O (pure (normalized_shared_pattern $pid $canon $len) $canon (vars_to_indices (' $as_vars)))
     (- (norm_as_vars $pid $as_vars))
     (- (norm_len $pid $len))))

;; -----------------------------------------------------------------------------
;; STAGE 150–189: Dynamic Dual-Support Evaluation
;; -----------------------------------------------------------------------------
;; Request: (eval_pattern_dual <qid> <key_id> <canon_body> <vars_tuple_term>)
;;   <vars_tuple_term> e.g. (tuple (var 0) (var 1) (var 2)) for substitution trace.
;;   Note: complete_match_count counts all distinct substitutions of variables in
;;   <canon_body>; distinct_key_support counts distinct <key_term> bindings
;;   satisfying (<key_atom> . <canon_body>).

(exec (eval 150 prepare_dual_queries)
  (, (eval_pattern_dual $qid $key_id $body $vars_tuple)
     (define_key_spec $key_id $key_atom $key_term))
  (O (pure (dual_key_lits $qid $key_term $kq) $kq
       (cons , (append (' (($key_atom) $body)))))
     (pure (dual_match_query $qid $mquery) $mquery
       (indices_to_vars (cons , (' $body))))
     (pure (dual_match_lits_raw $qid $vars_tuple $mq_raw) $mq_raw
       (cons , (' $body)))
     (pure (dual_body_len $qid $len) $len (size-atom (' $body)))))

(exec (eval 155 spawn_dual_evaluators)
  (, (dual_key_lits $qid $key_term $kq)
     (dual_match_query $qid $mquery)
     (dual_match_lits_raw $qid $vars_tuple $mq_raw))
  (O (pure $kexec $kexec
       (indices_to_vars (' (exec (eval 165 run_key_witness) $kq (O (+ (dual_key_witness $qid $key_term)))))))
     (pure $sexec $sexec
       (indices_to_vars (' (exec (eval 166 run_subst_witness) $mq_raw (O (+ (dual_subst_witness $qid $vars_tuple)))))))
     (+ (dual_key_pending $qid))
     (+ (complete_match_count $qid 0))
     (+ (exec (eval 160 run_match_count)
          $mquery
          (O (count (complete_match_count $qid $mcnt) $mcnt $mquery)
             (- (complete_match_count $qid 0)))))
     (- (dual_key_lits $qid $key_term $kq))
     (- (dual_match_query $qid $mquery))
     (- (dual_match_lits_raw $qid $vars_tuple $mq_raw))))

;; -----------------------------------------------------------------------------
;; STAGE 190–215: Distinct-Key Witness Counting, Fallbacks & Relative Support
;; -----------------------------------------------------------------------------
(exec (eval 190 count_distinct_keys)
  (, (dual_key_pending $qid)
     (dual_key_witness $qid $k))
  (O (count (distinct_key_support $qid $kcnt) $kcnt $k)
     (- (dual_key_pending $qid))))

(exec (eval 192 zero_distinct_keys_fallback)
  (, (dual_key_pending $qid))
  (O (+ (distinct_key_support $qid 0))
     (- (dual_key_pending $qid))))

;; Preserve human-verifiable bindings when (TRACK_WITNESSES TRUE) is set;
;; otherwise clean up witness facts at stage 235.
(exec (eval 195 record_key_binding_trace)
  (, (TRACK_WITNESSES TRUE)
     (dual_key_witness $qid $k))
  (O (+ (distinct_key_binding $qid $k))))

(exec (eval 195 record_subst_trace)
  (, (TRACK_WITNESSES TRUE)
     (dual_subst_witness $qid $tup))
  (O (+ (complete_substitution $qid $tup))))

;; Compute relative support (both rational pair and guarded f64 ratio)
(exec (eval 200 compute_dual_relative_support_nz)
  (, (eval_pattern_dual $qid $key_id $body $vt)
     (distinct_key_support $qid $kcnt)
     (key_domain_size $key_id $tot))
  (O (pure (dual_tot_gt_zero $qid $ok) $ok
       (gt_i64 (i64_from_string $tot) (i64_from_string 0)))
     (+ (relative_support_ratio $qid $kcnt $tot))))

(exec (eval 202 compute_dual_relative_f64)
  (, (dual_tot_gt_zero $qid true)
     (distinct_key_support $qid $kcnt)
     (eval_pattern_dual $qid $key_id $body $vt)
     (key_domain_size $key_id $tot))
  (O (pure (relative_key_support $qid $rel) $rel
       (f64_to_string
         (div_f64 (f64_from_string $kcnt) (f64_from_string $tot))))
     (- (dual_tot_gt_zero $qid true))))

(exec (eval 202 zero_domain_relative_f64)
  (, (dual_tot_gt_zero $qid false))
  (O (+ (relative_key_support $qid 0.0))
     (- (dual_tot_gt_zero $qid false))))

;; -----------------------------------------------------------------------------
;; STAGE 220–240: Emit Comparison Record & Cleanup Internal State
;; -----------------------------------------------------------------------------
(exec (eval 220 emit_comparison_record)
  (, (eval_pattern_dual $qid $key_id $body $vt)
     (dual_body_len $qid $len)
     (complete_match_count $qid $mcnt)
     (distinct_key_support $qid $kcnt)
     (key_domain_size $key_id $tot)
     (relative_key_support $qid $rel))
  (O (+ (comparison_pattern_record
          (id $qid)
          (key_id $key_id)
          (pattern $body)
          (length $len)
          (complete_matches $mcnt)
          (distinct_key_support $kcnt)
          (key_domain_size $tot)
          (relative_support $rel)))))

(exec (eval 235 cleanup_dual_witnesses)
  (, (distinct_key_support $qid $kcnt)
     (dual_key_witness $qid $k))
  (O (- (dual_key_witness $qid $k))))

(exec (eval 236 cleanup_subst_witnesses)
  (, (complete_match_count $qid $mcnt)
     (dual_subst_witness $qid $t))
  (O (- (dual_subst_witness $qid $t))))
