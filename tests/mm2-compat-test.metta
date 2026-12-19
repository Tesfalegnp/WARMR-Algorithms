;; TEST-AUX src/conjunction/utils.metta
;; TEST-AUX src/conjunction/candidate-abstraction.metta
;; TEST-AUX src/conjunction/conjunction-expansion.metta
;; TEST-AUX src/surprisingness/dispatch.metta
;; TEST-AUX src/surprisingness/isurp.metta
;; TEST-AUX src/surprisingness/truth-values.metta
;; TEST-AUX src/surprisingness/jsd.metta
;; TEST-AUX src/conjunction/conjunction-pipeline.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker.metta

(INPUT COMPAT_MODE mm2)
(INPUT ROOT_PATTERN (Inheritance $x $y))
(INPUT DB db)
(INPUT DB-SIZE 60)
(INPUT NORMALIZATION TRUE)
(INPUT MIN-SUPPORT 5)
(INPUT MAX-SIZE 3)
(INPUT SUPPORT-MODE cached)
(INPUT SURP-MODE isurp)

;; Standalone JSD identical-TV edge case (0.0)
(emp-tv-of edge-identical (EMPTV 0.5 0.1))
(est-tv-of edge-identical (STV 0.5 0.1))
(EXPECTED-RESULT jsd-identical-zero (jsd-surp-of edge-identical 0.0))

;; Full MM2-compatible pipeline results on ugly-sodaDrinker (60 facts)
(EXPECTED-RESULT mm2-compat-man-ugly-soda (frequent-with-surprisingness ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) (, (Inheritance $a man) (Inheritance $a ugly) (Inheritance $a sodaDrinker)) 5 0.8333333333333334))
(EXPECTED-RESULT mm2-compat-generic-3 (frequent-with-surprisingness ((Inheritance (var 0) (var 1)) (Inheritance (var 0) (var 2)) (Inheritance (var 0) (var 3))) (, (Inheritance $a $b) (Inheritance $a $c) (Inheritance $a $d)) 630 0.6984126984126985))
(EXPECTED-RESULT mm2-compat-reverse-3 (frequent-with-surprisingness ((Inheritance (var 0) (var 1)) (Inheritance (var 2) (var 1)) (Inheritance (var 3) (var 1))) (, (Inheritance $a $b) (Inheritance $c $b) (Inheritance $d $b)) 12000 0.9333333333333333))
