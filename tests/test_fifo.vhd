library ieee;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fifo;

entity test_fifo is
end entity;

architecture behaviour of test_fifo is
	constant halfPeriod: time := 1 ns;
	signal clk: std_logic := '0';
	signal rst: std_logic := '1';
	signal write_en: std_logic := '0';
	signal write_addr: integer range 0 to 7 := 0;
	signal read_en: std_logic := '0';
	signal read_addr: integer range 0 to 7 := 0;
	signal din: std_logic_vector(7 downto 0) := (others=>'0');
	signal dout: std_logic_vector(7 downto 0);
	signal dout_valid: std_logic;
begin
	dut: entity fifo
		generic map(dataWidth=>8, memoryDepth=>8)
		port map(
			clk=>clk, rst=>rst,
			write_en=>write_en, write_addr=>write_addr,
			read_en=>read_en, read_addr=>read_addr,
			din=>din, dout=>dout, dout_valid=>dout_valid);

	process
	begin
		rst <= '1';
		for i in 0 to 3 loop
			wait for halfPeriod; clk <= '1';
			wait for halfPeriod; clk <= '0';
		end loop;
		rst <= '0';

		for i in 0 to 7 loop
			write_en <= '1';
			write_addr <= i;
			din <= std_logic_vector(to_unsigned(i*10, 8));
			wait for halfPeriod; clk <= '1';
			wait for halfPeriod; clk <= '0';
		end loop;
		write_en <= '0';

		for i in 0 to 7 loop
			read_en <= '1';
			read_addr <= i;
			wait for halfPeriod; clk <= '1';
			wait for halfPeriod;
			assert dout_valid = '1';
			assert to_integer(unsigned(dout)) = i*10
				report "FIFO read mismatch" severity error;
			clk <= '0';
		end loop;

		report "Generic FIFO test completed" severity note;
		wait;
	end process;
end behaviour;
