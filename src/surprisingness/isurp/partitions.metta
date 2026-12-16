;; =============================================================================
;; src/surprisingness/isurp/partitions.metta
;; =============================================================================
;; Purpose:
;;   Enumerates non-trivial partitions of an indexed conjunctive pattern and
;;   materializes their constituent blocks for independence-based surprisingness.
;;
;; Input:
;;   (indexed-pattern $pattern)
;;
;; Outputs:
;;   (partitions-of $pattern $partitions)
;;   (do-ji-prob-request $pattern $partitions)
;;   (partition $pattern $partition)
;;   (block $pattern $partition $block)
;;   (surp_status isurp $pattern skipped_single_clause)  [if |pattern| < 2]
;;
;; Priority Namespace: warmr_surp s030..s038
;; =============================================================================

(exec (warmr_surp s030 isurp_check_pattern_size)
  (, (indexed-pattern $pattern))
  (O (pure (isurp-pattern-len $pattern $len) $len (size-atom (' $pattern)))))

(exec (warmr_surp s031 isurp_skip_trivial_pattern)
  (, (indexed-pattern $pattern)
     (isurp-pattern-len $pattern $len)
     (DEF isurp_emit_skip_fn $sp $st))
  (O (pure (isurp-nontrivial? $pattern $ok) $ok
       (gt_i64 (i64_from_string $len) (i64_from_string 1)))
     (+ (exec (warmr_surp s032 isurp_generate_partitions) $sp $st))))

(DEF isurp_emit_skip_fn
  (, (indexed-pattern $pattern)
     (isurp-nontrivial? $pattern $ok))
  (O (+ (exec (warmr_surp s033 isurp_mark_trivial)
          (, (isurp-nontrivial? $p false))
          (O (+ (surp_status isurp $p skipped_single_clause)))))
     (+ (exec (warmr_surp s033 isurp_do_partitions)
          (, (isurp-nontrivial? $p true))
          (O (pure (partitions-of $p $parts) $parts (partitions (' $p)))
             (pure (ji-prob-partitions-of $p $parts2) $parts2 (partitions (' $p)))
             (pure (do-ji-prob-request $p $parts3) $parts3 (partitions (' $p))))))))

;; Unroll partition list into (partition $pattern $partition)
(exec (warmr_surp s035 isurp_partition_iterator)
  (, (partitions-of $pattern $rem)
     (exec (warmr_surp s035 isurp_partition_iterator) $src $sink))
  (O (pure (partition $pattern $part) $part (car-atom (' $rem)))
     (pure (partitions-of $pattern $tail) $tail (cdr-atom (' $rem)))
     (- (partitions-of $pattern $rem))
     (+ (exec (warmr_surp s035 isurp_partition_iterator) $src $sink))))

;; Prepare block unroll copy per partition
(exec (warmr_surp s036 isurp_copy_partition_blocks)
  (, (partition $pattern $partition))
  (O (+ (isurp-copy-partition $pattern $partition $partition))))

;; Unroll blocks inside each partition into (block $pattern $partition $block)
(exec (warmr_surp s037 isurp_block_iterator)
  (, (isurp-copy-partition $pattern $partition $rem)
     (exec (warmr_surp s037 isurp_block_iterator) $src $sink))
  (O (pure (block $pattern $partition $blk) $blk (car-atom (' $rem)))
     (pure (isurp-copy-partition $pattern $partition $tail) $tail (cdr-atom (' $rem)))
     (- (isurp-copy-partition $pattern $partition $rem))
     (+ (exec (warmr_surp s037 isurp_block_iterator) $src $sink))))

