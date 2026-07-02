import 'dart:ffi';

void main() {
  try {
    final lib = DynamicLibrary.open('dds (2).dll');
    print('Successfully opened DLL');
    
    try {
      lib.lookup('SolveBoard');
      print('SolveBoard function found!');
    } catch(e) {
      print('SolveBoard function NOT found: \');
    }
  } catch(e) {
    print('Failed to open DLL: \');
  }
}
