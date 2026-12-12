# SPDX-License-Identifier: GPL-2.0-or-later
#
# Sets RADIOBERRY_VERSION from tools/version.sh (the newest release tag in
# the history, as `git describe` writes it) at configure time and writes a
# header with it into the build tree.

# A package build passes -DRADIOBERRY_VERSION=..., having no git history.
if(NOT DEFINED RADIOBERRY_VERSION)
    set(RADIOBERRY_VERSION "unknown")
    execute_process(
        COMMAND sh ${CMAKE_SOURCE_DIR}/tools/version.sh ${CMAKE_SOURCE_DIR}
        OUTPUT_VARIABLE _rb_version
        OUTPUT_STRIP_TRAILING_WHITESPACE
        ERROR_QUIET
        RESULT_VARIABLE _rb_version_result)
    if(_rb_version_result EQUAL 0 AND _rb_version)
        set(RADIOBERRY_VERSION "${_rb_version}")
    endif()
endif()

configure_file(${CMAKE_CURRENT_LIST_DIR}/version.hpp.in
               ${CMAKE_BINARY_DIR}/generated/radioberry/version.hpp @ONLY)
