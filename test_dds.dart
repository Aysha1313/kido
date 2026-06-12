import 'dart:ffi';
void main() {
  print('Loading dds.dll...');
  try {
    final lib = DynamicLibrary.open('dds.dll');
    print('Library loaded successfully!');
    try {
      final func = lib.lookup('SolveBoard');
      print('Found SolveBoard: $func');
    } catch (e) {
      print('Error looking up SolveBoard: $e');
    }
  } catch (e) {
    print('Error loading DLL: $e');
  }
}
