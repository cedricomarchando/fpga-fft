library ieee;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;

-- Generic synchronous memory FIFO with external read/write addresses.
entity fifo is
	generic(
		dataWidth: integer := 96;
		memoryDepth: integer := 512);
	port(
		clk: in std_logic;
		rst: in std_logic;
		write_en: in std_logic;
		write_addr: in integer range 0 to memoryDepth-1;
		read_en: in std_logic;
		read_addr: in integer range 0 to memoryDepth-1;
		din: in std_logic_vector(dataWidth-1 downto 0);
		dout: out std_logic_vector(dataWidth-1 downto 0);
		dout_valid: out std_logic);
end entity;

architecture ar of fifo is
	type memory_t is array(0 to memoryDepth-1) of
		std_logic_vector(dataWidth-1 downto 0);
	signal memory: memory_t;
begin
	process(clk)
	begin
		if rising_edge(clk) then
			if rst = '1' then
				dout <= (others=>'0');
				dout_valid <= '0';
			else
				if write_en = '1' then
					memory(write_addr) <= din;
				end if;

				dout_valid <= read_en;
				if read_en = '1' then
					dout <= memory(read_addr);
				end if;
			end if;
		end if;
	end process;
end ar;
