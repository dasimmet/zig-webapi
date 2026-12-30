//! Stateless wrapper for the ECMAScript `Math` global object.
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Math

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const zjb = webapi.zjb;

// Constants
/// Euler's number (`Math.E`).
pub const E: f64 = std.math.e;
/// Natural logarithm of 10 (`Math.LN10`).
pub const LN10: f64 = std.math.ln10;
/// Natural logarithm of 2 (`Math.LN2`).
pub const LN2: f64 = std.math.ln2;
/// Base-10 logarithm of `e` (`Math.LOG10E`).
pub const LOG10E: f64 = std.math.log10e;
/// Base-2 logarithm of `e` (`Math.LOG2E`).
pub const LOG2E: f64 = std.math.log2e;
/// Ratio of circumference to diameter (`Math.PI`).
pub const PI: f64 = std.math.pi;
/// Square root of 1/2 (`Math.SQRT1_2`).
pub const SQRT1_2: f64 = std.math.sqrt1_2;
/// Square root of 2 (`Math.SQRT2`).
pub const SQRT2: f64 = std.math.sqrt2;

// Public functions
/// Returns the absolute value (`Math.abs(x)`).
pub fn abs(x: f64) f64 {
    return call1("abs", x);
}
/// Returns the arccosine in radians (`Math.acos(x)`).
pub fn acos(x: f64) f64 {
    return call1("acos", x);
}
/// Returns the hyperbolic arccosine (`Math.acosh(x)`).
pub fn acosh(x: f64) f64 {
    return call1("acosh", x);
}
/// Returns the arcsine in radians (`Math.asin(x)`).
pub fn asin(x: f64) f64 {
    return call1("asin", x);
}
/// Returns the hyperbolic arcsine (`Math.asinh(x)`).
pub fn asinh(x: f64) f64 {
    return call1("asinh", x);
}
/// Returns the arctangent in radians (`Math.atan(x)`).
pub fn atan(x: f64) f64 {
    return call1("atan", x);
}
/// Returns the angle in radians between positive x-axis and `(x, y)`
/// (`Math.atan2(y, x)`).
pub fn atan2(y: f64, x: f64) f64 {
    return call2("atan2", y, x);
}
/// Returns the hyperbolic arctangent (`Math.atanh(x)`).
pub fn atanh(x: f64) f64 {
    return call1("atanh", x);
}
/// Returns the cube root (`Math.cbrt(x)`).
pub fn cbrt(x: f64) f64 {
    return call1("cbrt", x);
}
/// Rounds upward to the nearest integer (`Math.ceil(x)`).
pub fn ceil(x: f64) f64 {
    return call1("ceil", x);
}
/// Returns the number of leading zero bits of a 32-bit integer (`Math.clz32`).
pub fn clz32(x: i32) i32 {
    return zjb.global("Math").call("clz32", .{x}, i32);
}
/// Returns the cosine of `x` radians (`Math.cos(x)`).
pub fn cos(x: f64) f64 {
    return call1("cos", x);
}
/// Returns the hyperbolic cosine (`Math.cosh(x)`).
pub fn cosh(x: f64) f64 {
    return call1("cosh", x);
}
/// Returns `e^x` (`Math.exp(x)`).
pub fn exp(x: f64) f64 {
    return call1("exp", x);
}
/// Returns `e^x - 1` (`Math.expm1(x)`).
pub fn expm1(x: f64) f64 {
    return call1("expm1", x);
}
/// Rounds downward to the nearest integer (`Math.floor(x)`).
pub fn floor(x: f64) f64 {
    return call1("floor", x);
}
/// Rounds to the nearest 32-bit single-precision float (`Math.fround(x)`).
pub fn fround(x: f64) f64 {
    return call1("fround", x);
}
/// Returns `sqrt(x^2 + y^2)` (`Math.hypot(x, y)`).
pub fn hypot(x: f64, y: f64) f64 {
    return call2("hypot", x, y);
}
/// Returns the C-like 32-bit integer multiplication result (`Math.imul(a, b)`).
pub fn imul(a: i32, b: i32) i32 {
    return zjb.global("Math").call("imul", .{ a, b }, i32);
}
/// Returns the natural logarithm (`Math.log(x)`).
pub fn log(x: f64) f64 {
    return call1("log", x);
}
/// Returns the base-10 logarithm (`Math.log10(x)`).
pub fn log10(x: f64) f64 {
    return call1("log10", x);
}
/// Returns `ln(1 + x)` (`Math.log1p(x)`).
pub fn log1p(x: f64) f64 {
    return call1("log1p", x);
}
/// Returns the base-2 logarithm (`Math.log2(x)`).
pub fn log2(x: f64) f64 {
    return call1("log2", x);
}
/// Returns the larger of `a` and `b` (`Math.max(a, b)`).
pub fn max(a: f64, b: f64) f64 {
    return call2("max", a, b);
}
/// Returns the smaller of `a` and `b` (`Math.min(a, b)`).
pub fn min(a: f64, b: f64) f64 {
    return call2("min", a, b);
}
/// Returns `base^exponent` (`Math.pow(base, exponent)`).
pub fn pow(base: f64, exponent: f64) f64 {
    return call2("pow", base, exponent);
}
/// Returns a pseudo-random floating-point number in `[0, 1)` (`Math.random()`).
pub fn random() f64 {
    return zjb.global("Math").call("random", .{}, f64);
}
/// Rounds to the nearest integer (`Math.round(x)`).
pub fn round(x: f64) f64 {
    return call1("round", x);
}
/// Returns `-1`, `0`, or `1` matching the sign of `x` (`Math.sign(x)`).
pub fn sign(x: f64) f64 {
    return call1("sign", x);
}
/// Returns the sine of `x` radians (`Math.sin(x)`).
pub fn sin(x: f64) f64 {
    return call1("sin", x);
}
/// Returns the hyperbolic sine (`Math.sinh(x)`).
pub fn sinh(x: f64) f64 {
    return call1("sinh", x);
}
/// Returns the square root (`Math.sqrt(x)`).
pub fn sqrt(x: f64) f64 {
    return call1("sqrt", x);
}
/// Returns the tangent of `x` radians (`Math.tan(x)`).
pub fn tan(x: f64) f64 {
    return call1("tan", x);
}
/// Returns the hyperbolic tangent (`Math.tanh(x)`).
pub fn tanh(x: f64) f64 {
    return call1("tanh", x);
}
/// Returns the integer part of `x` by removing fractional digits (`Math.trunc`).
pub fn trunc(x: f64) f64 {
    return call1("trunc", x);
}

// Private declarations
fn call1(comptime method: []const u8, x: f64) f64 {
    return zjb.global("Math").call(method, .{x}, f64);
}

fn call2(comptime method: []const u8, a: f64, b: f64) f64 {
    return zjb.global("Math").call(method, .{ a, b }, f64);
}
