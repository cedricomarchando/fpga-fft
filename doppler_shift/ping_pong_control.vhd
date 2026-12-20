library ieee;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;

-- Controls two 256-bin banks.  write_bank is written for one frame,
-- while read_bank is read; the banks swap after each completed write frame.
entity ping_pong_control is
	generic(
		frameSize: integer := 256;
		shiftBits: integer := 8);
	port(
		clk: in std_logic;
		rst: in std_logic;
		shift_bins: in unsigned(shiftBits-1 downto 0);
		din_valid: in std_logic;
		write_en: out std_logic;
		write_bank: out std_logic;
		write_addr: out integer range 0 to frameSize-1;
		read_en: out std_logic;
		read_bank: out std_logic;
		read_addr: out integer range 0 to frameSize-1;
		swap: out std_logic;
		dout_valid: out std_logic);
end entity;

architecture ar of ping_pong_control is
	signal write_bank_reg: std_logic := '0';
	signal read_bank_reg: std_logic := '1';
	signal write_count: integer range 0 to frameSize-1 := 0;
	signal read_count: integer range 0 to frameSize-1 := 0;
	signal reading: std_logic := '0';

	function mod_frame(value: integer) return integer is
		variable result: integer;
	begin
		result := value mod frameSize;
		if result < 0 then
			result := result + frameSize;
		end if;
		return result;
	end function;
begin
	write_en <= din_valid;
	write_addr <= write_count;
	write_bank <= write_bank_reg;
	read_bank <= read_bank_reg;
	read_en <= reading;
	read_addr <= mod_frame(read_count - to_integer(shift_bins));
	dout_valid <= reading;

	process(clk)
	begin
		if rising_edge(clk) then
			swap <= '0';
			if rst = '1' then
				write_bank_reg <= '0';
				read_bank_reg <= '1';
				write_count <= 0;
				read_count <= 0;
				reading <= '0';
			else
				if din_valid = '1' then
					if write_count = frameSize-1 then
						write_count <= 0;
						write_bank_reg <= not write_bank_reg;
						read_bank_reg <= not read_bank_reg;
						reading <= '1';
						swap <= '1';
					else
						write_count <= write_count + 1;
					end if;
				end if;

				if reading = '1' then
					if read_count = frameSize-1 then
						read_count <= 0;
					else
						read_count <= read_count + 1;
					end if;
				end if;
			end if;
		end if;
	end process;
end ar;
