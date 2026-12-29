import 'package:airdash/helpers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps ordinary names', () {
    expect(safeFilename('photo.jpg'), 'photo.jpg');
    expect(safeFilename('My file (1).tar.gz'), 'My file (1).tar.gz');
    expect(safeFilename('.hidden'), '.hidden');
    expect(safeFilename('åäö 日本.txt'), 'åäö 日本.txt');
  });

  test('removes directory parts', () {
    expect(safeFilename('../../.bashrc'), '.bashrc');
    expect(safeFilename('/etc/passwd'), 'passwd');
    expect(safeFilename(r'..\..\Startup\evil.bat'), 'evil.bat');
    expect(safeFilename(r'C:\Windows\evil.dll'), 'evil.dll');
    expect(safeFilename('a/b\\c.txt'), 'c.txt');
  });

  test('replaces characters Windows does not allow', () {
    expect(safeFilename('C:evil.txt'), 'C_evil.txt');
    expect(safeFilename('file.txt:stream'), 'file.txt_stream');
    expect(safeFilename('a<b>c"d|e?f*g\u0000.txt'), 'a_b_c_d_e_f_g_.txt');
  });

  test('falls back for empty and dot names', () {
    expect(safeFilename(''), 'file');
    expect(safeFilename('.'), 'file');
    expect(safeFilename('..'), 'file');
    expect(safeFilename('...'), 'file');
    expect(safeFilename('../'), 'file');
    expect(safeFilename('foo/..'), 'file');
    expect(safeFilename('  '), 'file');
  });

  test('drops trailing dots and spaces', () {
    expect(safeFilename('name. . '), 'name');
  });
}
