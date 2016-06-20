symfile = open("2048-gb-dx.sym", "a")

symfile.write('\n')

for line in open("constants.asm"):
    line = line.strip()
    if line.startswith("H_"):
        name = line.split()[0]
        address = line.split('EQU')[1].strip().split()[0].strip("$")
        symfile.write('00:{} {}\n'.format(address, name))
