;; =============================================================================
;; tests/m8-surprisingness-i-ii-test.metta
;; =============================================================================
;; Milestone 8 — Surprisingness_I & Surprisingness_II (Paper A: Ke et al.)
;;
;; Verifies:
;;   1. Surprisingness_I:
;;      - Paper A Example 1 (AB -> 0.0, AC -> 0.0, BC -> 0.8)
;;      - Paper A Section V.B corpus via WARMR conj_frequent_pattern + SURP_DENOM 10000
;;        (BC -> 0.8 positively surprising, DC -> 0.8 negatively surprising, BE/DE -> 0.0)
;;      - 3-clause incomplete subpatterns (missing partitions safely excluded)
;;      - 3-clause multiple applicable partitions (minimum selection)
;;      - Zero-support pattern -> 1.0, missing-all-partitions -> no_applicable_partition,
;;        single-clause -> skipped_single_clause
;;   2. Surprisingness_II:
;;      - Paper A Example 2 exact formula verification (AB -> ~0.01935, AC -> ~0.01075,
;;        AD -> ~0.00358), documenting Paper A's printed arithmetic typo on AB
;;      - Multiple superpatterns minimum selection
;;      - Missing Type-2 superpattern / zero denominator -> Null
;; =============================================================================

;; TEST-AUX src/surprisingness/surp-i.metta
;; TEST-AUX src/surprisingness/surp-ii.metta

;; -----------------------------------------------------------------------------
;; 1. Paper A Example 1 (Surp_I)
;; -----------------------------------------------------------------------------
(SURP_PROB ((ex1A)) 1.0)
(SURP_PROB ((ex1B)) 0.5)
(SURP_PROB ((ex1C)) 0.001)
(SURP_PROB ((ex1A) (ex1B)) 0.5)
(SURP_PROB ((ex1A) (ex1C)) 0.001)
(SURP_PROB ((ex1B) (ex1C)) 0.0001)

(SURP_I_REQ ((ex1A) (ex1B)))
(SURP_I_REQ ((ex1A) (ex1C)))
(SURP_I_REQ ((ex1B) (ex1C)))
(SURP_I_REQ ((ex1A)))

;; -----------------------------------------------------------------------------
;; 2. Paper A Section V.B Corpus (N=10000, conj_frequent_pattern adapter)
;; -----------------------------------------------------------------------------
(SURP_DENOM 10000)
(conj_frequent_pattern 1 ((female (var 0))) 5000)
(conj_frequent_pattern 1 ((male (var 0))) 5000)
(conj_frequent_pattern 1 ((nurse (var 0))) 10)
(conj_frequent_pattern 1 ((singer (var 0))) 8)
(conj_frequent_pattern 2 ((female (var 0)) (nurse (var 0))) 9)
(conj_frequent_pattern 2 ((male (var 0)) (nurse (var 0))) 1)
(conj_frequent_pattern 2 ((female (var 0)) (singer (var 0))) 4)
(conj_frequent_pattern 2 ((male (var 0)) (singer (var 0))) 4)

(SURP_I_REQ ((female (var 0)) (nurse (var 0))))
(SURP_I_REQ ((male (var 0)) (nurse (var 0))))
(SURP_I_REQ ((female (var 0)) (singer (var 0))))
(SURP_I_REQ ((male (var 0)) (singer (var 0))))

;; -----------------------------------------------------------------------------
;; 3. 3-Clause Multi-Partition & Incomplete Database Cases + Edge Cases (Surp_I)
;; -----------------------------------------------------------------------------
;; All blocks present: P(p0)=0.5, P(p1)=0.5, P(p2)=0.2 -> E_3 = 0.05;
;; P(p0,p1)=0.4 -> {p0p1, p2} => E = 0.08;
;; P(p0,p2)=0.1 -> {p0p2, p1} => E = 0.05;
;; P(p1,p2)=0.2 -> {p1p2, p0} => E = 0.1;
;; With P(p0,p1,p2)=0.06: deviations are |0.06-0.08|/0.08=0.25, |0.06-0.05|/0.05=0.2, |0.06-0.1|/0.1=0.4 => min = 0.2!
(SURP_PROB ((p0)) 0.5)
(SURP_PROB ((p1)) 0.5)
(SURP_PROB ((p2)) 0.2)
(SURP_PROB ((p0) (p1)) 0.4)
(SURP_PROB ((p0) (p2)) 0.1)
(SURP_PROB ((p1) (p2)) 0.2)
(SURP_PROB ((p0) (p1) (p2)) 0.06)
(SURP_I_REQ ((p0) (p1) (p2)))

;; Incomplete subpatterns: only singletons + (i0, i1) exist; (i0, i2) & (i1, i2) absent!
;; E_3 = 0.5*0.5*0.2 = 0.05 (d=0.6); {i0i1, i2} => 0.4*0.2 = 0.08 (d=0.0!) -> min = 0.0
(SURP_PROB ((i0)) 0.5)
(SURP_PROB ((i1)) 0.5)
(SURP_PROB ((i2)) 0.2)
(SURP_PROB ((i0) (i1)) 0.4)
(SURP_PROB ((i0) (i1) (i2)) 0.08)
(SURP_I_REQ ((i0) (i1) (i2)))

;; Zero-support pattern with valid partition -> 1.0
(SURP_PROB ((ex1A) (z0)) 0.0)
(SURP_PROB ((z0)) 0.2)
(SURP_I_REQ ((ex1A) (z0)))

;; All partitions inapplicable (m1 missing)
(SURP_PROB ((m0)) 0.5)
(SURP_PROB ((m0) (m1)) 0.1)
(SURP_I_REQ ((m0) (m1)))

;; -----------------------------------------------------------------------------
;; 4. Paper A Example 2 (Surp_II) + Multi-Superpattern + Null
;; -----------------------------------------------------------------------------
(SURP_PROB ((ex2A) (ex2B)) 0.000079)
(SURP_PROB ((ex2A) (ex2C)) 0.000046)
(SURP_PROB ((ex2A) (ex2D)) 0.000028)
(SURP_PROB ((ex2M)) 0.00031)
(SURP_PROB ((ex2B)) 0.00005)
(SURP_PROB ((ex2C)) 0.00003)
(SURP_PROB ((ex2D)) 0.000018)
(SURP_PROB ((ex2W)) 0.0002)
(SURP_PROB ((ex2M2)) 0.000316) ;; exact fit (~0.000079 = 0.000316 * 0.00005 / 0.0002)

(type2-superpattern ((ex2A) (ex2B)) ((ex2M)) ((ex2B)) ((ex2W)))
(type2-superpattern ((ex2A) (ex2C)) ((ex2M)) ((ex2C)) ((ex2W)))
(type2-superpattern ((ex2A) (ex2D)) ((ex2M)) ((ex2D)) ((ex2W)))

;; Multi-superpattern case: M vs M2 on ((ex2Multi)) -> min must pick M2 (0.0)!
(SURP_PROB ((ex2Multi)) 0.000079)
(type2-superpattern ((ex2Multi)) ((ex2M)) ((ex2B)) ((ex2W)))
(type2-superpattern ((ex2Multi)) ((ex2M2)) ((ex2B)) ((ex2W)))

;; Zero denominator guard -> Null
(SURP_PROB ((ex2ZeroW)) 0.0)
(SURP_PROB ((ex2ZeroPat)) 0.0001)
(type2-superpattern ((ex2ZeroPat)) ((ex2M)) ((ex2B)) ((ex2ZeroW)))

;; Absent superpattern -> Null
(SURP_PROB ((ex2NoSup)) 0.01)

(SURP_II_REQ ((ex2A) (ex2B)))
(SURP_II_REQ ((ex2A) (ex2C)))
(SURP_II_REQ ((ex2A) (ex2D)))
(SURP_II_REQ ((ex2Multi)))
(SURP_II_REQ ((ex2ZeroPat)))
(SURP_II_REQ ((ex2NoSup)))

;; =============================================================================
;; Assertions
;; =============================================================================
(EXPECTED-RESULT surp_i_ex1_ab     (surp-i-of ((ex1A) (ex1B)) 0.0))
(EXPECTED-RESULT surp_i_ex1_ac     (surp-i-of ((ex1A) (ex1C)) 0.0))
(EXPECTED-RESULT surp_i_ex1_bc     (surp-i-of ((ex1B) (ex1C)) 0.8))
(EXPECTED-RESULT surp_i_trivial    (surp-i-status ((ex1A)) skipped_single_clause))

(EXPECTED-RESULT surp_i_vb_fn      (surp-i-of ((female (var 0)) (nurse (var 0))) 0.7999999999999999))
(EXPECTED-RESULT surp_i_vb_mn      (surp-i-of ((male (var 0)) (nurse (var 0))) 0.8))
(EXPECTED-RESULT surp_i_vb_fs      (surp-i-of ((female (var 0)) (singer (var 0))) 0.0))
(EXPECTED-RESULT surp_i_vb_ms      (surp-i-of ((male (var 0)) (singer (var 0))) 0.0))

(EXPECTED-RESULT surp_i_3clause    (surp-i-of ((p0) (p1) (p2)) 0.1999999999999999))
(EXPECTED-RESULT surp_i_incomplete (surp-i-of ((i0) (i1) (i2)) 1.7347234759768068e-16))
(EXPECTED-RESULT surp_i_zero_sup   (surp-i-of ((ex1A) (z0)) 1.0))
(EXPECTED-RESULT surp_i_missing    (surp-i-status ((m0) (m1)) no_applicable_partition))

(EXPECTED-RESULT surp_ii_ex2_ab    (surp-ii-of ((ex2A) (ex2B)) 0.019354838709677365))
(EXPECTED-RESULT surp_ii_ex2_ac    (surp-ii-of ((ex2A) (ex2C)) 0.01075268817204298))
(EXPECTED-RESULT surp_ii_ex2_ad    (surp-ii-of ((ex2A) (ex2D)) 0.0035842293906809693))
(EXPECTED-RESULT surp_ii_multi_min (surp-ii-of ((ex2Multi)) 0.0))
(EXPECTED-RESULT surp_ii_zero_w    (surp-ii-of ((ex2ZeroPat)) Null))
(EXPECTED-RESULT surp_ii_no_sup    (surp-ii-of ((ex2NoSup)) Null))
