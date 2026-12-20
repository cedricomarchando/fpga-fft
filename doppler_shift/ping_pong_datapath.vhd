library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;

-- Two single-port RAMs selected for writes and reads by the control unit.
entity ping_pong_datapath is
	generic(frameSize: integer := 256);
	port(
		clk: in std_logic;
		rst: in std_logic;
		write_en: in std_logic;
		write_bank: in std_logic;
		write_addr: in integer range 0 to frameSize-1;
		read_en: in std_logic;
		read_bank: in std_logic;
		read_addr: in integer range 0 to frameSize-1;
		din: in complex;
		dout: out complex;
		dout_valid: out std_logic);
end entity;

architecture ar of ping_pong_datapath is
	constant dataWidth: integer := COMPLEXWIDTH*2;
	type memory_t is array(0 to frameSize-1) of
		std_logic_vector(dataWidth-1 downto 0);
	signal ping: memory_t;
	signal pong: memory_t;
	signal din_vector: std_logic_vector(dataWidth-1 downto 0);
begin
	din_vector <= std_logic_vector(din.re) & std_logic_vector(din.im);

	process(clk)
	begin
		if rising_edge(clk) then
			if rst = '1' then
				dout_valid <= '0';
				dout <= to_complex(0, 0);
			else
				dout_valid <= read_en;

				if write_bank = '0' then
					if write_en = '1' then
						ping(write_addr) <= din_vector;
					end if;
					if read_en = '1' and read_bank = '1' then
						dout.re <= signed(pong(read_addr)(dataWidth-1 downto COMPLEXWIDTH));
						dout.im <= signed(pong(read_addr)(COMPLEXWIDTH-1 downto 0));
					end if;
				else
					if write_en = '1' then
						pong(write_addr) <= din_vector;
					end if;
					if read_en = '1' and read_bank = '0' then
						dout.re <= signed(ping(read_addr)(dataWidth-1 downto COMPLEXWIDTH));
						dout.im <= signed(ping(read_addr)(COMPLEXWIDTH-1 downto 0));
					end if;
				end if;
			end if;
		end if;
	end process;
end ar;
