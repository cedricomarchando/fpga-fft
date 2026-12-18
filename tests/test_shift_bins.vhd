library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use ieee.math_real.all;
use std.textio.all;
use work.fft_types.all;
use work.shift_bin;

entity test_shift_bins is
end entity;

architecture behaviour of test_shift_bins is
	constant frameSize: integer := 256;
	constant clockHalfPeriod: time := 1 ns;

	signal clk: std_logic := '0';
	signal rst: std_logic := '1';
	signal shift_bins: unsigned(7 downto 0) := (others=>'0');
	signal din: complex := to_complex(0, 0);
	signal din_valid: std_logic := '1';
	signal dout: complex;
	signal dout_valid: std_logic;
	signal din_re: signed(COMPLEXWIDTH-1 downto 0);
	signal din_im: signed(COMPLEXWIDTH-1 downto 0);
	signal dout_re: signed(COMPLEXWIDTH-1 downto 0);
	signal dout_im: signed(COMPLEXWIDTH-1 downto 0);
	file output_file : text open write_mode is "test_shift_bins.dat";
begin
	dut: entity shift_bin
		generic map(dataBits=>32, twBits=>24)
		port map(
			clk=>clk,
			rst=>rst,
			shift_bins=>shift_bins,
			din=>din,
			din_valid=>din_valid,
			dout=>dout,
			dout_valid=>dout_valid);

	din_re <= din.re;
	din_im <= din.im;
	dout_re <= dout.re;
	dout_im <= dout.im;

	process
		type arr_t is array(0 to frameSize-1) of complex;
		variable input_frame: arr_t;
		variable input_index: integer := 0;
		variable output_index: integer := 0;
		variable output_count: integer := 0;
	begin
		for i in 0 to frameSize-1 loop
			input_frame(i) := to_complex(i*4, integer(1024.0*sin(MATH_2_PI*real(i)/real(frameSize))));
		end loop;

		rst <= '1';
		for i in 0 to 3 loop
			wait for clockHalfPeriod;
			clk <= '1';
			wait for clockHalfPeriod;
			clk <= '0';
		end loop;

		rst <= '0';
		shift_bins <= (others=>'0');

		for i in 0 to 4095 loop
			din <= input_frame(input_index);
			wait for clockHalfPeriod;
			clk <= '1';
			wait for 1 ns;

			if dout_valid = '1' then
				write(output_file, integer'image(output_index) & ": " & complex_str(dout) & LF);
				output_index := (output_index + 1);
				output_count := output_count + 1;
			end if;

			clk <= '0';
			wait for clockHalfPeriod;
			input_index := (input_index + 1) mod frameSize;
		end loop;

		report "Captured " & integer'image(output_count) & " valid shift_bin samples" severity note;
		file_close(output_file);
		wait;
	end process;
end behaviour;
