library ieee;
library work;
use std.textio.all;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;
use work.fft256_wide;

entity test_fft256_wide_serial is
end test_fft256_wide_serial;

architecture behaviour of test_fft256_wide_serial is
	signal clk: std_logic := '0';
	signal din: complex;
	signal phase: unsigned(7 downto 0);
	signal dout: complex;
	constant delay: integer := 359;
begin
	fft: entity fft256_wide generic map(dataBits=>32, twBits=>24)
		port map(clk,din,phase,dout);
	process
		variable i1,i2,o1,o2: integer := 0;
		variable ii, oi: unsigned(7 downto 0);
		variable inputPerm: unsigned(7 downto 0);
		variable outputPerm: unsigned(7 downto 0);

		type arr_t is array(0 to 1023) of integer;
		variable arr: arr_t;
	begin
		for I in 0 to 511 loop
			arr(I*2) := (I*I) rem 1024;
			arr(I*2+1) := (I*(I+13)) rem 1024;
		end loop;
		phase <= (others=>'0');
		for I in 0 to 255 loop
			din <= to_complex(0,0);
			wait for 1 ns; clk <= '1'; wait for 1 ns; clk <= '0';
			phase <= phase+1;
		end loop;

		for I in 0 to 511+delay loop
			i2 := I/256;
			i1 := I rem 256;
			o2 := (I-delay)/256;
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

			i1 := to_integer(inputPerm) + i2*256;

			if I >= 512 then
				din <= to_complex(0,0);
			else
				din <= to_complex(arr(i1*2),arr(i1*2+1));
			end if;

			if I >= delay then
				write(output, integer'image(to_integer(outputPerm) + o2*256) & ": ");
				write(output, complex_str(dout) & LF);
			end if;
			wait for 1 ns; clk <= '1'; wait for 1 ns; clk <= '0';
		end loop;

		wait;
	end process;
end behaviour;
