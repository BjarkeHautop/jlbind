/*
 * An ALTREP class that lets an `RRef` be saved: R writes external pointers as
 * null, but lets ALTREP vectors serialize themselves. This one is written as
 * the client's `.jlbind_saved_state()` and rebuilt by JLBind on first use.
 * It lives here, not in the library, since R must find it when loading.
 *
 * Changing how libraries are called? Bump `.library_abi` in R/runtime.R.
 */

#include <R.h>
#include <Rinternals.h>
#include <R_ext/Altrep.h>
#include <R_ext/Rdynload.h>

static R_altrep_class_t state_class;

static R_xlen_t state_length(SEXP x)
{
    return 0;
}

static void *state_dataptr(SEXP x, Rboolean writable)
{
    return (void *)1;
}

/* The state is written inside a list of length one, because after unserializing
 * R replaces the attributes of the result with those of the hook (none), which
 * would drop the state's names. */
static SEXP state_serialized(SEXP x)
{
    SEXP ns = PROTECT(R_FindNamespace(R_altrep_data2(x)));
    SEXP call = PROTECT(
        Rf_lang2(Rf_install(".jlbind_saved_state"), R_altrep_data1(x)));
    SEXP state = PROTECT(Rf_eval(call, ns));
    SEXP wrapped = PROTECT(Rf_allocVector(VECSXP, 1));
    SET_VECTOR_ELT(wrapped, 0, state);
    UNPROTECT(4);
    return wrapped;
}

static SEXP state_unserialize(SEXP class, SEXP state)
{
    return state;
}

/* Called by JLBind, through R_GetCCallable(), with a new reference and the name
 * of the package it belongs to, a character vector. */
static SEXP jlbind_state_hook(SEXP ref, SEXP package)
{
    return R_new_altrep(state_class, ref, package);
}

/* In call.c. */
SEXP jlbind_entries(SEXP handle, SEXP symbols, SEXP package);
SEXP jlbind_call(SEXP args);
SEXP jlbind_set_threads(SEXP address, SEXP threads);

static const R_CallMethodDef call_methods[] = {
    {"jlbind_entries", (DL_FUNC)&jlbind_entries, 3},
    {"jlbind_set_threads", (DL_FUNC)&jlbind_set_threads, 2},
    {NULL, NULL, 0}};

static const R_ExternalMethodDef external_methods[] = {
    {"jlbind_call", (DL_FUNC)&jlbind_call, -1},
    {NULL, NULL, 0}};

void R_init_jlbind(DllInfo *dll)
{
    R_registerRoutines(dll, NULL, call_methods, NULL, external_methods);
    R_useDynamicSymbols(dll, FALSE);

    state_class = R_make_altinteger_class("jlbind_state", "jlbind", dll);
    R_set_altrep_Length_method(state_class, state_length);
    R_set_altvec_Dataptr_method(state_class, state_dataptr);
    R_set_altrep_Serialized_state_method(state_class, state_serialized);
    R_set_altrep_Unserialize_method(state_class, state_unserialize);
    R_RegisterCCallable("jlbind", "jlbind_state_hook",
                        (DL_FUNC)&jlbind_state_hook);
}
