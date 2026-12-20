library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;
use work.ping_pong_control;
use work.ping_pong_datapath;

entity ping_pong_bin is
	generic(frameSize: integer := 256);
	port(
		clk: in std_logic;
		rst: in std_logic;
		shift_bins: in unsigned(7 downto 0);
		din: in complex;
		din_valid: in std_logic;
		dout: out complex;
		dout_valid: out std_logic);
end entity;

architecture ar of ping_pong_bin is
	signal write_en: std_logic;
	signal write_bank: std_logic;
	signal write_addr: integer range 0 to frameSize-1;
	signal read_en: std_logic;
	signal read_bank: std_logic;
	signal read_addr: integer range 0 to frameSize-1;
	signal swap: std_logic;
	signal control_dout_valid: std_logic;
begin
	control: entity ping_pong_control
		generic map(frameSize=>frameSize, shiftBits=>8)
		port map(
			clk=>clk, rst=>rst, shift_bins=>shift_bins,
			din_valid=>din_valid,
			write_en=>write_en, write_bank=>write_bank, write_addr=>write_addr,
			read_en=>read_en, read_bank=>read_bank, read_addr=>read_addr,
			swap=>swap, dout_valid=>control_dout_valid);

	datapath: entity ping_pong_datapath
		generic map(frameSize=>frameSize)
		port map(
			clk=>clk, rst=>rst,
			write_en=>write_en, write_bank=>write_bank, write_addr=>write_addr,
			read_en=>read_en, read_bank=>read_bank, read_addr=>read_addr,
			din=>din, dout=>dout, dout_valid=>dout_valid);
end ar;
