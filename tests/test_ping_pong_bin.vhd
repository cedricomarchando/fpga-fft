library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;

entity test_ping_pong_bin is
end entity;

architecture behaviour of test_ping_pong_bin is
	constant frameSize: integer := 256;
	constant halfPeriod: time := 1 ns;
	signal clk: std_logic := '0';
	signal rst: std_logic := '1';
	signal shift_bins: unsigned(7 downto 0) := to_unsigned(255, 8);
	signal din: complex := to_complex(0, 0);
	signal din_valid: std_logic := '0';
	signal dout: complex;
	signal dout_valid: std_logic;
begin
	dut: entity work.ping_pong_bin
		generic map(frameSize=>frameSize)
		port map(
			clk=>clk, rst=>rst, shift_bins=>shift_bins,
			din=>din, din_valid=>din_valid,
			dout=>dout, dout_valid=>dout_valid);

	process
		variable input_index: integer := 0;
		variable output_index: integer := 0;
		variable output_frame: integer := 0;
		variable current_shift: integer := 255;
		variable source_index: integer;
		variable expected_re: integer;
		variable expected_im: integer;
	begin
		rst <= '1';
		for i in 0 to 3 loop
			wait for halfPeriod;
			clk <= '1';
			wait for halfPeriod;
			clk <= '0';
		end loop;

		rst <= '0';
		din_valid <= '1';
		din <= to_complex(0, 0);

		for cycle in 0 to 131327 loop
			din <= to_complex(input_index, -input_index);

			wait for halfPeriod;
			clk <= '1';
			wait for halfPeriod;

			if dout_valid = '1' then
				source_index := output_index - current_shift;
				if source_index < 0 then
					source_index := source_index + frameSize;
				end if;
				expected_re := source_index;
				expected_im := -source_index;

				assert to_integer(dout.re) = expected_re
					report "ping_pong_bin real mismatch: frame="
						& integer'image(output_frame)
						& " shift=" & integer'image(current_shift)
						& " output=" & integer'image(output_index)
						& " expected=" & integer'image(expected_re)
						& " got=" & integer'image(to_integer(dout.re))
					severity error;
				assert to_integer(dout.im) = expected_im
					report "ping_pong_bin imaginary mismatch: frame="
						& integer'image(output_frame)
						& " shift=" & integer'image(current_shift)
						& " output=" & integer'image(output_index)
						& " expected=" & integer'image(expected_im)
						& " got=" & integer'image(to_integer(dout.im))
					severity error;

				output_index := output_index + 1;
				if output_index = frameSize then
					output_index := 0;
					output_frame := output_frame + 1;

					if output_frame < 512 then
						if output_frame <= 256 then
							current_shift := 255 - output_frame;
						else
							current_shift := output_frame - 256;
						end if;
						if current_shift < 0 then
							current_shift := 0;
						end if;
						shift_bins <= to_unsigned(current_shift, 8);
					end if;
				end if;
			end if;

			clk <= '0';
			wait for halfPeriod;

			input_index := input_index + 1;
			if input_index = frameSize then
				input_index := 0;
			end if;
		end loop;

		assert output_frame >= 512
			report "ping_pong_bin test did not receive 512 output frames"
			severity error;
		report "ping_pong_bin circular shift test completed" severity note;
		wait;
	end process;
end behaviour;
