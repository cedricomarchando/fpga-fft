library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;
use work.fft256_wide_wrapper_fft;
use work.fft256_wide_wrapper_ifft;
use work.ping_pong_bin;

-- Streaming 256-bin frequency-domain circular shift:
-- forward FFT -> reordered ping-pong frame -> inverse FFT.
entity shift_bin is
	generic(dataBits: integer := 32; twBits: integer := 24);
	port(
		clk: in std_logic;
		rst: in std_logic;
		shift_bins: in unsigned(7 downto 0);
		din: in complex;
		din_valid: in std_logic;
		dout: out complex;
		dout_valid: out std_logic);
end entity;

architecture ar of shift_bin is
	constant frameSize: integer := 256;
	constant fftDelay: integer := 871;

	signal fft_phase: unsigned(7 downto 0);
	signal ifft_phase: unsigned(7 downto 0);
	signal fft_dout: complex;
	signal fft_dout_re: signed(COMPLEXWIDTH-1 downto 0);
	signal fft_dout_im: signed(COMPLEXWIDTH-1 downto 0);
	signal ping_pong_din_valid: std_logic;
	signal fft_valid_count: integer range 0 to fftDelay;
	signal ping_pong_dout: complex;
	signal ping_pong_dout_re: signed(COMPLEXWIDTH-1 downto 0);
	signal ping_pong_dout_im: signed(COMPLEXWIDTH-1 downto 0);
	signal ping_pong_dout_valid: std_logic;
	signal ifft_dout: complex;
	signal ifft_valid_pipe: std_logic_vector(fftDelay downto 0);
begin
	fft: entity fft256_wide_wrapper_fft
		generic map(dataBits=>dataBits, twBits=>twBits)
		port map(clk=>clk, din=>din, phase=>fft_phase, dout=>fft_dout);

	fft_dout_re <= fft_dout.re;
	fft_dout_im <= fft_dout.im;

	ping_pong_inst: entity ping_pong_bin
		generic map(frameSize=>frameSize)
		port map(
			clk=>clk, rst=>rst, shift_bins=>shift_bins,
			din=>fft_dout, din_valid=>ping_pong_din_valid,
			dout=>ping_pong_dout, dout_valid=>ping_pong_dout_valid);

	ping_pong_dout_re <= ping_pong_dout.re;
	ping_pong_dout_im <= ping_pong_dout.im;

	ifft: entity fft256_wide_wrapper_ifft
		generic map(dataBits=>dataBits, twBits=>twBits)
		port map(clk=>clk, din=>ping_pong_dout, phase=>ifft_phase, dout=>ifft_dout);

	dout <= ifft_dout;

	process(clk)
	begin
		if rising_edge(clk) then
			if rst = '1' then
				fft_phase <= (others=>'0');
				ifft_phase <= (others=>'0');
				fft_valid_count <= 0;
				ifft_valid_pipe <= (others=>'0');
			else
				if din_valid = '1' then
					if fft_phase = frameSize-1 then
						fft_phase <= (others=>'0');
					else
						fft_phase <= fft_phase + 1;
					end if;

					if fft_valid_count < fftDelay then
						fft_valid_count <= fft_valid_count + 1;
					end if;
				end if;

				if ping_pong_dout_valid = '1' then
					if ifft_phase = frameSize-1 then
						ifft_phase <= (others=>'0');
					else
						ifft_phase <= ifft_phase + 1;
					end if;
				end if;

				ifft_valid_pipe <= ifft_valid_pipe(fftDelay-1 downto 0)
					& ping_pong_dout_valid;
			end if;
		end if;
	end process;

	ping_pong_din_valid <= din_valid when fft_valid_count = fftDelay else '0';
	dout_valid <= ifft_valid_pipe(fftDelay);
end ar;
