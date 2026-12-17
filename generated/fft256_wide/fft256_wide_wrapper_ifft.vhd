
library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;
use work.fft256_wide;
use work.fft256_wide_oreorderer1;

use work.fft256_wide_ireorderer1;

-- 1 interleaved channels, natural order
-- phase should be 0,1,2,3,4,5,6,...
-- din should be ch0d0, ch1d0, ch2d0, ch3d0, ch0d1, ch1d1, ... (if 4 channels)
-- delay is 871
entity fft256_wide_wrapper_ifft is
	generic(dataBits: integer := 24; twBits: integer := 12);
	port(clk: in std_logic;
		din: in complex;
		phase: in unsigned(8-1 downto 0);
		dout: out complex
		);
end entity;
architecture ar of fft256_wide_wrapper_ifft is
	signal core_din, core_dout: complex;
	signal core_phase: unsigned(8-1 downto 0);
	signal oreorderer_phase: unsigned(8-1 downto 0);
begin

	ireorder: entity fft256_wide_ireorderer1 generic map(dataBits=>dataBits)
		port map(clk=>clk, phase=>phase, din=>din, dout=>core_din);

	core_phase <= phase - 256 + 1 when rising_edge(clk);

	core: entity fft256_wide generic map(dataBits=>dataBits, twBits=>twBits, inverse=>true)
		port map(clk=>clk, phase=>core_phase(8-1 downto 0), din=>core_din, dout=>core_dout);
	
	oreorderer_phase <= core_phase - 359 + 1 when rising_edge(clk);
	
	oreorderer: entity fft256_wide_oreorderer1 generic map(dataBits=>dataBits)
		port map(clk=>clk, phase=>oreorderer_phase, din=>core_dout, dout=>dout);
end ar;
