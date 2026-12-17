library ieee;
library work;
use std.textio.all;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use ieee.math_real.all;
use work.fft_types.all;
use work.fft256_wide_wrapper_ifft;

entity test_ifft256_peak is
end test_ifft256_peak;

architecture behaviour of test_ifft256_peak is
	signal clk: std_logic := '0';
	-- din is sampled on each rising edge. dout is the streaming FFT result.
	signal din: complex;
	-- phase identifies the current position in the 256-sample FFT frame.
	signal phase: unsigned(7 downto 0);
	signal dout: complex;
	signal wave_din_re, wave_din_im: signed(COMPLEXWIDTH-1 downto 0);
	signal wave_dout_re, wave_dout_im: signed(COMPLEXWIDTH-1 downto 0);
	signal wave_output_bin: unsigned(7 downto 0) := (others=>'0');
	signal wave_output_valid: std_logic := '0';
	constant delay: integer := 871;
	constant testBin: integer := 64;
	constant sampleAmplitude: integer := 1024;
	file output_file : text open write_mode is "test_ifft256_peak.dat";
begin
	fft: entity fft256_wide_wrapper_ifft generic map(dataBits=>32, twBits=>24)
		port map(clk,din,phase,dout);

	wave_din_re <= din.re;
	wave_din_im <= din.im;
	wave_dout_re <= dout.re;
	wave_dout_im <= dout.im;

	process
		variable i1: integer := 0;
		variable angle: real;

		type arr_t is array(0 to 255) of complex;
		variable arr: arr_t;
	begin
		-- negative complex exponential: exp(-j*2*pi*testBin*n/256)
		for I in 0 to 255 loop
			angle := MATH_2_PI * real(testBin) * real(I) / 256.0;
			arr(I) := to_complex(
				integer(cos(angle) * real(sampleAmplitude)),
				integer(-sin(angle) * real(sampleAmplitude)));
		end loop;

		write(output_file, "TIME_BIN " & integer'image(testBin) & LF);
		for I in 0 to 255 loop
			write(output_file, "TIME " & integer'image(I) & ": " &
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

			phase <= to_unsigned(i1, 8);

			if I >= delay and I-delay < 256 then
				wave_output_bin <= to_unsigned(I-delay, 8);
				wave_output_valid <= '1';
			else
				wave_output_bin <= (others=>'0');
				wave_output_valid <= '0';
			end if;

			if I >= 256 then
				din <= to_complex(0,0);
			else
				din <= arr(I);
			end if;

			if I >= delay and I-delay < 256 then
				write(output_file, integer'image(I-delay) & ": ");
				write(output_file, complex_str(dout) & LF);
			end if;
			wait for 1 ns; clk <= '1'; wait for 1 ns; clk <= '0';
		end loop;

		file_close(output_file);
		wait;
	end process;
end behaviour;
