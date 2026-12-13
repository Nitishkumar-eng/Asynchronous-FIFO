.PHONY: test
test:
	@set -e; for spec in "3 5 3" "7 2 4" "5 7 1"; do \
	  set -- $$spec; \
	  iverilog -g2012 -s tb_async_fifo -Ptb_async_fifo.W=$$1 -Ptb_async_fifo.R=$$2 -Ptb_async_fifo.A=$$3 -o sim.vvp async_fifo.sv tb_async_fifo.sv; \
	  vvp sim.vvp; \
	done

.PHONY: formal
formal:
	sh formal/prove.sh
