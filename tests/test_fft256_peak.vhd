library ieee;
library work;
use std.textio.all;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use ieee.math_real.all;
use work.fft_types.all;
use work.fft256_wide;

entity test_fft256_peak is
end test_fft256_peak;

architecture behaviour of test_fft256_peak is
	signal clk: std_logic := '0';
	-- din is sampled on each rising edge. dout is the streaming FFT result.
	signal din: complex;
	-- phase identifies the current position in the 256-sample FFT frame.
	signal phase: unsigned(7 downto 0);
	signal dout: complex;
	constant delay: integer := 359;
	constant testBin: integer := 64;
	constant sampleAmplitude: integer := 1024;
begin
	fft: entity fft256_wide generic map(dataBits=>32, twBits=>24)
		port map(clk,din,phase,dout);

	process
		variable i1,o1: integer := 0;
		variable ii, oi: unsigned(7 downto 0);
		variable inputPerm: unsigned(7 downto 0);
		variable outputPerm: unsigned(7 downto 0);
		variable angle: real;

		type arr_t is array(0 to 255) of complex;
		variable arr: arr_t;
	begin
		for I in 0 to 255 loop
			angle := MATH_2_PI * real(testBin) * real(I) / 256.0;
			arr(I) := to_complex(
				integer(cos(angle) * real(sampleAmplitude)),
				integer(-sin(angle) * real(sampleAmplitude)));
		end loop;

		write(output, "TIME_BIN " & integer'image(testBin) & LF);
		for I in 0 to 255 loop
			write(output, "TIME " & integer'image(I) & ": " &
				integer'image(to_integer(arr(I).re)) & " " &
				integer'image(to_integer(arr(I).im)) & LF);
		end loop;

		phase <= (others=>'0');
		for I in 0 to 255 loop
			din <= to_complex(0,0);
			wait for 1 ns; clk <= '1'; wait for 1 ns; clk <= '0';
			phase <= phase+1;
		end loop;

		for I in 0 to 511+delay loop
			i1 := I rem 256;
			o1 := (I-delay) rem 256;

			phase <= to_unsigned(i1, 8);
			ii := to_unsigned(i1, 8);
			if I >= delay then
				oi := to_unsigned(o1, 8);
			else
				oi := (others=>'0');
			end if;

			inputPerm := ii(0)&ii(1)&ii(2)&ii(3)&ii(7)&ii(6)&ii(5)&ii(4);
			outputPerm := oi(0)&oi(1)&oi(2)&oi(3)&oi(4)&oi(5)&oi(6)&oi(7);
			i1 := to_integer(inputPerm);

			if I >= 256 then
				din <= to_complex(0,0);
			else
				din <= arr(i1);
			end if;

			if I >= delay and I-delay < 256 then
				write(output, integer'image(to_integer(outputPerm)) & ": ");
				write(output, complex_str(dout) & LF);
			end if;
			wait for 1 ns; clk <= '1'; wait for 1 ns; clk <= '0';
		end loop;

		wait;
	end process;
end behaviour;
