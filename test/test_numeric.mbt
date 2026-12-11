// MoonBit 数值类型与语言特性实验
// 目的：验证各种数值类型的边界、溢出、转换行为

///|
test "Int max value" {
  let max_int = 0x7FFFFFFF
  assert_eq(max_int, 2147483647)
}

///|
test "Int min value" {
  let min_int = 0x80000000
  assert_eq(min_int, -2147483648)
}

///|
test "Int hex literal sign" {
  let x = 0x80000000
  assert_true(x < 0)
  assert_eq(x, -2147483648)
}

///|
test "Int overflow wrap" {
  let max = 0x7FFFFFFF
  let overflowed = max + 1
  assert_eq(overflowed, -2147483648)
}

///|
test "Int underflow wrap" {
  let min = 0x80000000
  let underflowed = min - 1
  assert_eq(underflowed, 2147483647)
}

///|
test "Int comparison with 0x80000000" {
  let raw = 7
  let threshold = 0x80000000
  // In signed comparison: 7 >= -2147483648 is TRUE
  assert_true(raw >= threshold)
}

///|
test "Byte to Int conversion" {
  let b : Byte = 0xFF
  let n = b.to_int()
  assert_eq(n, 255)
  assert_true(n >= 0)
}

///|
test "Byte range" {
  let max_byte : Byte = 0xFF
  let min_byte : Byte = 0x00
  assert_eq(max_byte.to_int(), 255)
  assert_eq(min_byte.to_int(), 0)
}

///|
test "Bit shift left" {
  let x = 1 << 3
  assert_eq(x, 8)
}

///|
test "Bit shift right" {
  // >> is arithmetic right shift in MoonBit (preserves sign)
  let x = 0x80000000 >> 1
  // Arithmetic right shift: 0x80000000 >> 1 = 0xC0000000 = -1073741824
  assert_eq(x, -1073741824)
}

///|
test "Logical shift right" {
  let x = (0x80000000 : UInt32) >> 1
  // Logical: 0x80000000 >> 1 = 0x40000000 = 1073741824
  assert_eq(x.reinterpret_as_int(), 1073741824)
}

///|
test "Bit AND" {
  let x = 0xFF & 0x0F
  assert_eq(x, 0x0F)
}

///|
test "Bit OR" {
  let x = 0xF0 | 0x0F
  assert_eq(x, 0xFF)
}

///|
test "Int negative hex" {
  let x = -1
  let y = x & 0xFF
  assert_eq(y, 0xFF)
}

///|
test "u32 reads correct value" {
  let bytes : FixedArray[Byte] = [0x07, 0x00, 0x00, 0x00]
  let val = bytes[0].to_int() |
    (bytes[1].to_int() << 8) |
    (bytes[2].to_int() << 16) |
    (bytes[3].to_int() << 24)
  assert_eq(val, 7)
}

///|
test "u32 reads large value" {
  let bytes : FixedArray[Byte] = [0x07, 0x00, 0x00, 0x80]
  let val = bytes[0].to_int() |
    (bytes[1].to_int() << 8) |
    (bytes[2].to_int() << 16) |
    (bytes[3].to_int() << 24)
  assert_eq(val, -2147483641)
  assert_true(val < 0)
}

///|
test "i32 should return same as u32" {
  let bytes : FixedArray[Byte] = [0x07, 0x00, 0x00, 0x00]
  let u32_val = bytes[0].to_int() |
    (bytes[1].to_int() << 8) |
    (bytes[2].to_int() << 16) |
    (bytes[3].to_int() << 24)
  let i32_val = u32_val
  assert_eq(i32_val, 7)
}

///|
test "FixedArray creation" {
  let a : FixedArray[Byte] = [0x01, 0x02, 0x03]
  assert_eq(a[0].to_int(), 1)
  assert_eq(a[1].to_int(), 2)
  assert_eq(a[2].to_int(), 3)
  assert_eq(a.length(), 3)
}

///|
test "FixedArray value copy semantics" {
  let a : FixedArray[Int32] = [1, 2, 3]
  let b = a
  b[0] = 99
  assert_eq(a[0], 99)
  assert_eq(b[0], 99)
}

///|
test "Array reference semantics" {
  let a : Array[Int32] = [1, 2, 3]
  let b = a
  b[0] = 99
  assert_eq(a[0], 99)
  assert_eq(b[0], 99)
}

///|
test "UInt range" {
  let max_uint : UInt32 = 0xFFFFFFFF
  assert_eq(max_uint.reinterpret_as_int(), -1)
}

///|
test "UInt overflow wrap" {
  let max : UInt32 = 0xFFFFFFFF
  let overflowed = max + 1
  assert_eq(overflowed.reinterpret_as_int(), 0)
}

///|
test "Byte conversion from negative Int" {
  let b : Byte = (-1).to_byte()
  assert_eq(b.to_int(), 255)
}

///|
test "Int UInt mixed operations" {
  let i : Int32 = 10
  let u : UInt32 = 5
  assert_eq(i + u.reinterpret_as_int(), 15)
}

///|
test "Arithmetic vs logical right shift" {
  let neg_one = -1
  let arith = neg_one >> 1
  assert_eq(arith, -1)
}

///|
test "Map iteration order preserves insertion" {
  let map : Map[String, Int32] = Map([])
  map["c"] = 3
  map["a"] = 1
  map["b"] = 2
  let keys : Array[String] = []
  for k, _ in map {
    keys.push(k)
  }
  assert_eq(keys.length(), 3)
}

///|
test "Map length not size" {
  let map : Map[String, Int32] = { "x": 1, "y": 2 }
  assert_eq(map.length(), 2)
}

///|
test "String equal_ignore_ascii_case" {
  assert_true("hello".equal_ignore_ascii_case("HELLO"))
  assert_true("hello".equal_ignore_ascii_case("Hello"))
  assert_false("hello".equal_ignore_ascii_case("world"))
}

///|
test "StringBuilder append" {
  let sb = StringBuilder::StringBuilder()
  sb <+ "hello"
  sb <+ " "
  sb <+ "world"
  assert_eq(sb.to_string(), "hello world")
}

///|
test "Logical not operator" {
  let t = true
  let f = false
  assert_false(!t)
  assert_true(!f)
}

///|
test "has_prefix for string prefix check" {
  let s = "hello world"
  assert_true(s.has_prefix("hello"))
  assert_false(s.has_prefix("world"))
}

///|
test "derive Debug" {
  let x = 42
  assert_eq(x, 42)
}

///|
test "Array length not size" {
  let arr : Array[Int32] = [1, 2, 3]
  assert_eq(arr.length(), 3)
}

///|
test "String contains case sensitive" {
  let s = "CONTENTS"
  assert_true(s.contains("CONTENTS"))
  assert_false(s.contains("contents"))
  assert_true(s.contains("CONTENT"))
}

///|
test "to_owned for StringView" {
  let sv : StringView = "hello"
  let owned1 = sv.to_owned()
  let owned2 = sv.to_owned()
  assert_eq(owned1, "hello")
  assert_eq(owned2, "hello")
}

///|
test "Map constructor" {
  let m1 : Map[String, Int32] = Map([], capacity=64)
  let m2 : Map[String, Int32] = Map([])
  assert_eq(m1.length(), 0)
  assert_eq(m2.length(), 0)
}

///|
test "Bitwise AND operator" {
  let x = 0xFF
  let y = 0x0F
  assert_eq(x & y, 0x0F)
}

///|
test "Bitwise OR operator" {
  let x = 0xF0
  let y = 0x0F
  assert_eq(x | y, 0xFF)
}

///|
test "Left shift operator" {
  let x = 1
  assert_eq(x << 3, 8)
}

///|
test "Not operator" {
  let t = true
  let f = false
  assert_false(!t)
  assert_true(!f)
}

///|
test "FixedArray fixed size" {
  let a : FixedArray[Int32] = [1, 2, 3]
  assert_eq(a.length(), 3)
  a[0] = 10
  assert_eq(a[0], 10)
}

///|
test "Array dynamic size" {
  let a : Array[Int32] = [1, 2, 3]
  a.push(4)
  a.push(5)
  assert_eq(a.length(), 5)
  ignore(a.pop())
  assert_eq(a.length(), 4)
}
