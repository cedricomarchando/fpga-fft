library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;
use work.fifo;
use work.fifo_control_bin;

entity fifo_bin is
	generic(
		frameSize: integer := 256;
		memoryDepth: integer := 512);
	port(
		clk: in std_logic;
		rst: in std_logic;
		shift_bins: in unsigned(7 downto 0);
		din: in complex;
		din_valid: in std_logic;
		dout: out complex;
		dout_valid: out std_logic);
end entity;

architecture ar of fifo_bin is
	constant dataWidth: integer := COMPLEXWIDTH*2;
	signal write_en, read_en: std_logic;
	signal write_addr, read_addr: integer range 0 to memoryDepth-1;
	signal fifo_din, fifo_dout: std_logic_vector(dataWidth-1 downto 0);
begin
	fifo_din <= std_logic_vector(din.re) & std_logic_vector(din.im);

	control: entity fifo_control_bin
		generic map(frameSize=>frameSize, memoryDepth=>memoryDepth)
		port map(
			clk=>clk, rst=>rst, shift_bins=>shift_bins,
			din_valid=>din_valid,
			write_en=>write_en, write_addr=>write_addr,
			read_en=>read_en, read_addr=>read_addr,
			dout_valid=>open);

	memory: entity fifo
		generic map(dataWidth=>dataWidth, memoryDepth=>memoryDepth)
		port map(
			clk=>clk, rst=>rst,
			write_en=>write_en, write_addr=>write_addr,
			read_en=>read_en, read_addr=>read_addr,
			din=>fifo_din, dout=>fifo_dout,
			dout_valid=>dout_valid);

	dout.re <= signed(fifo_dout(COMPLEXWIDTH*2-1 downto COMPLEXWIDTH));
	dout.im <= signed(fifo_dout(COMPLEXWIDTH-1 downto 0));
end ar;
