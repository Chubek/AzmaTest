/* AzmaTest.i
 * Conditional binding interface template.
 *
 * This file contains all supported language blocks and per-language XFeats.
 * Generation is controlled by bindings/GenerateBindings.sh.
 *
 * Directives consumed by GenerateBindings.sh:
 *   %azma.iflang <Language>
 *   %azma.iffeat <feature-id>
 *   %azma.end
 */

%module AzmaTest

%{
#include "AzmaIDL.h"
%}

%include "stdint.i"
%include "stddef.i"

/* Shared surface */
%include "AzmaIDL.h"

/* ---------------------------- Python ---------------------------- */
%azma.iflang Python
%pythoncode %{
class AzmaDocument:
    pass
%}

%azma.iffeat decorators
%pythoncode %{
def azma_binding(feature):
    def _wrap(obj):
        obj.__azma_feature__ = feature
        return obj
    return _wrap
%}
%azma.end

%azma.iffeat dynamic-typing
%pythoncode %{
def parse_any(source):
    return azma_idl_parse(source)
%}
%azma.end
%azma.end

/* ----------------------------- Tcl ----------------------------- */
%azma.iflang Tcl
%pragma(tcl) modulecode=%{
namespace eval azmatest {}
%}

%azma.iffeat command-dispatch
%pragma(tcl) modulecode=%{
proc azmatest::dispatch {cmd arg} {
    return [list $cmd $arg]
}
%}
%azma.end

%azma.iffeat embeddable-interpreter
%pragma(tcl) modulecode=%{
proc azmatest::make_interp {} {
    return [interp create]
}
%}
%azma.end
%azma.end

/* ---------------------------- Ruby ----------------------------- */
%azma.iflang Ruby
%azma.iffeat blocks
%insert(runtime) %{
static VALUE rb_azma_each_item(VALUE self) {
  if (!rb_block_given_p()) return self;
  rb_yield(self);
  return self;
}
%}
%azma.end

%azma.iffeat mixins
%insert(runtime) %{
static VALUE rb_azma_debug_name(VALUE self) {
  return rb_str_new_cstr("AzmaBinding");
}
%}
%azma.end
%azma.end

/* ------------------------------ D ------------------------------ */
%azma.iflang D
%azma.iffeat compile-time-reflection
%insert(runtime) %{
/* D-side reflection helpers are emitted in generated module wrappers. */
%}
%azma.end

%azma.iffeat native-c-interop
%insert(runtime) %{
/* D native C interop declarations map directly to AzmaIDL C API. */
%}
%azma.end
%azma.end

/* ---------------------------- Rust ----------------------------- */
%azma.iflang Rust
%azma.iffeat ownership-model
%insert(runtime) %{
/* Rust wrapper ownership policy hooks. */
%}
%azma.end

%azma.iffeat traits
%insert(runtime) %{
/* Rust trait-forwarding hooks for generated adapters. */
%}
%azma.end
%azma.end

/* ------------------------------ Go ----------------------------- */
%azma.iflang Go
%azma.iffeat goroutines
%insert(runtime) %{
/* Go async wrappers can dispatch parser operations in goroutines. */
%}
%azma.end

%azma.iffeat interfaces
%insert(runtime) %{
/* Go interface-backed adapters are emitted conditionally. */
%}
%azma.end
%azma.end

/* ---------------------------- OCaml ---------------------------- */
%azma.iflang OCaml
%azma.iffeat pattern-matching
%insert(runtime) %{
/* OCaml variant-friendly wrappers. */
%}
%azma.end

%azma.iffeat modules-functors
%insert(runtime) %{
/* OCaml functor-oriented organization helpers. */
%}
%azma.end
%azma.end

/* ---------------------------- Java ----------------------------- */
%azma.iflang Java
%azma.iffeat annotations
%typemap(javacode) AzmaIDLDocument %{
@SuppressWarnings("AzmaGenerated")
%}
%azma.end

%azma.iffeat garbage-collection
%insert(runtime) %{
/* Java GC-friendly finalizer/resource patterns. */
%}
%azma.end
%azma.end

/* ---------------------------- Guile ---------------------------- */
%azma.iflang Guile
%azma.iffeat scheme-macros
%insert(runtime) %{
/* Guile macro façade bindings. */
%}
%azma.end

%azma.iffeat repl-driven-extension
%insert(runtime) %{
/* Guile REPL-centric extension helpers. */
%}
%azma.end
%azma.end
