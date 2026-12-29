PY ?= python3
M  ?= cnn

test:     ; $(PY) tests/test_golden.py
data:     ; $(PY) dataset.py
train:    ; $(PY) train.py --model $(M)
quant:    ; $(PY) quantize.py --model $(M)
qat:      ; $(PY) quantize.py --model $(M) --qat
export:   ; $(PY) export.py --model $(M)
eval:     ; $(PY) evaluate.py --model $(M)
npu:      ; $(PY) make_vectors.py --count 50
all: test data train quant export eval
fallback: ; $(MAKE) train quant export eval M=mlp
smoke:
	EDGE_SYNTH=1 $(PY) synth_data.py
	EDGE_SYNTH=1 $(MAKE) all npu
	EDGE_SYNTH=1 $(MAKE) fallback
.PHONY: test data train quant qat export eval npu all fallback smoke
