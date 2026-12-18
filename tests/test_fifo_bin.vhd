library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;
use work.fifo_bin;

entity test_fifo_bin is
end entity;

architecture behaviour of test_fifo_bin is
	constant frameSize: integer := 8;
	constant halfPeriod: time := 1 ns;
	signal clk: std_logic := '0';
	signal rst: std_logic := '1';
	signal shift_bins: unsigned(7 downto 0) := to_unsigned(3, 8);
	signal din: complex := to_complex(0, 0);
	signal din_valid: std_logic := '0';
	signal dout: complex;
	signal dout_valid: std_logic;
	signal din_re: signed(COMPLEXWIDTH-1 downto 0);
	signal din_im: signed(COMPLEXWIDTH-1 downto 0);
	signal dout_re: signed(COMPLEXWIDTH-1 downto 0);
	signal dout_im: signed(COMPLEXWIDTH-1 downto 0);
begin
	dut: entity fifo_bin
		generic map(frameSize=>frameSize, memoryDepth=>16)
		port map(
			clk=>clk, rst=>rst, shift_bins=>shift_bins,
			din=>din, din_valid=>din_valid,
			dout=>dout, dout_valid=>dout_valid);

	din_re <= din.re;
	din_im <= din.im;
	dout_re <= dout.re;
	dout_im <= dout.im;

	process
		variable input_index: integer := 0;
		variable output_index: integer := 0;
		variable source_index: integer;
	begin
		rst <= '1';
		for i in 0 to 3 loop
			wait for halfPeriod; clk <= '1';
			wait for halfPeriod; clk <= '0';
		end loop;
		rst <= '0';
		din_valid <= '1';

		for cycle in 0 to 79 loop
			din <= to_complex(input_index*10, -input_index*10);
			wait for halfPeriod; clk <= '1';
			wait for halfPeriod;

			if dout_valid = '1' then
				source_index := output_index - 3;
				if source_index < 0 then
					source_index := source_index + frameSize;
				end if;
				assert to_integer(dout.re) = source_index*10
					report "fifo_bin real mismatch" severity error;
				assert to_integer(dout.im) = -source_index*10
					report "fifo_bin imaginary mismatch" severity error;

				output_index := output_index + 1;
				if output_index = frameSize then
					output_index := 0;
				end if;
			end if;

			clk <= '0';
			wait for halfPeriod;
			input_index := input_index + 1;
			if input_index = frameSize then input_index := 0; end if;
		end loop;

		report "fifo_bin test completed" severity note;
		wait;
	end process;
end behaviour;
