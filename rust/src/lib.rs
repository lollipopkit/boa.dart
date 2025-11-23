use std::os::raw::c_int;
use std::ptr;

use boa_engine::{Context, Source};

#[repr(C)]
pub struct BoaString {
    pub ptr: *mut u8,
    pub len: usize,
    pub capacity: usize,
}

impl BoaString {
    fn from_string(mut s: String) -> BoaString {
        let len = s.len();
        let capacity = s.capacity();
        let ptr = s.as_mut_ptr();
        std::mem::forget(s);
        BoaString { ptr, len, capacity }
    }
}

pub struct BoaRuntime {
    context: Context,
}

#[no_mangle]
pub extern "C" fn boa_new_runtime() -> *mut BoaRuntime {
    let rt = BoaRuntime {
        context: Context::default(),
    };
    Box::into_raw(Box::new(rt))
}

#[no_mangle]
pub unsafe extern "C" fn boa_free_runtime(rt: *mut BoaRuntime) {
    if !rt.is_null() {
        drop(Box::from_raw(rt));
    }
}

#[no_mangle]
pub unsafe extern "C" fn boa_eval(
    rt: *mut BoaRuntime,
    code_ptr: *const u8,
    code_len: usize,
    result_out: *mut BoaString,
    error_out: *mut BoaString,
) -> c_int {
    if rt.is_null() {
        return 2;
    }
    let rt = &mut *rt;

    let code_slice = std::slice::from_raw_parts(code_ptr, code_len);
    let code = match std::str::from_utf8(code_slice) {
        Ok(s) => s,
        Err(e) => {
            if !error_out.is_null() {
                *error_out = BoaString::from_string(e.to_string());
            }
            return 1;
        }
    };

    let source = Source::from_bytes(code);
    match rt.context.eval(source) {
        Ok(value) => {
            if !result_out.is_null() {
                let s = match value.to_string(&mut rt.context) {
                    Ok(js_str) => js_str
                        .to_std_string()
                        .unwrap_or_else(|_| "undefined".to_string()),
                    Err(_) => "undefined".to_string(),
                };
                *result_out = BoaString::from_string(s);
            }
            0
        }
        Err(e) => {
            if !error_out.is_null() {
                *error_out = BoaString::from_string(e.to_string());
            }
            2
        }
    }
}

#[no_mangle]
pub unsafe extern "C" fn boa_string_free(s: *mut BoaString) {
    if s.is_null() {
        return;
    }
    let s = &mut *s;
    if s.ptr.is_null() || s.capacity == 0 {
        return;
    }
    let _ = String::from_raw_parts(s.ptr, s.len, s.capacity);
    s.ptr = ptr::null_mut();
    s.len = 0;
    s.capacity = 0;
}
