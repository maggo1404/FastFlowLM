cmake_minimum_required(VERSION 3.22)
project(flm LANGUAGES CXX VERSION 0.1.0)

# Build type
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

# C++ standard
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(CMAKE_ERROR_ON_ABSOLUTE_INSTALL_DESTINATION ON)
set(CMAKE_ERROR_DEPRECATED ON)

# Output dirs
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_SOURCE_DIR}/out)
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY_RELEASE ${CMAKE_RUNTIME_OUTPUT_DIRECTORY})

# Sources
file(GLOB SOURCES "src/*.cpp" "runner/*.cpp" "common/*.cpp" "common/*/*.cpp" "server/*.cpp" "pull/*.cpp" )
file(GLOB HEADERS "include/*.hpp" "runner/*.hpp" "common/*.hpp" "common/*/*.hpp" "server/*.hpp" "pull/*.hpp")

add_executable(flm ${SOURCES} ${HEADERS})

# Common include dirs
target_include_directories(flm PUBLIC
  ${CMAKE_SOURCE_DIR}/include
  ${CMAKE_SOURCE_DIR}/runner
  ${CMAKE_SOURCE_DIR}/server
  ${CMAKE_SOURCE_DIR}/pull
)

# Platform specific settings
if(WIN32)
  # User-tweakable XRT settings
  set(XRT_INCLUDE_DIR C:/dev/XRT/src/runtime_src/core/include CACHE PATH "Where XRT headers live")
  set(XRT_LIB_DIR     C:/dev/xrtNPUfromDLL                       CACHE PATH "Where XRT libs live")

  target_include_directories(flm PUBLIC
    ${XRT_INCLUDE_DIR}
    C:/dev/boost_1_88_0
    C:/dev/vcpkg/installed/x64-windows/include/
  )

  target_compile_definitions(flm PUBLIC
    DISABLE_ABI_CHECK=1
    WIN32_LEAN_AND_MEAN
    NOMINMAX
    CURL_STATICLIB
    BOOST_ALL_NO_LIB
    BOOST_ALL_STATIC_LINK
    _CRT_SECURE_NO_WARNINGS
    _CRT_NONSTDC_NO_DEPRECATE
    _IS_WINDOWS_
  )

  target_link_directories(flm PUBLIC
    C:/dev/boost_1_88_0/stage/lib
    ${XRT_LIB_DIR}
    ${CMAKE_SOURCE_DIR}/lib
    C:/dev/vcpkg/installed/x64-windows/lib
  )

  if(MSVC)
    target_link_libraries(flm PUBLIC ${STATIC_LIBS})
  endif()

  target_link_libraries(flm PUBLIC
    xrt_coreutil
    q4_npu_eXpress
    llama_npu
    qwen_npu
    gemma_npu
    gemma_text_npu
    gpt_oss_npu
    whisper_npu
    qwen3vl_npu
    gemma_embedding
    dequant
    gemm
    lm_head
    npu_utils
    libcurl
    avformat
    avcodec
    avutil
    swscale
    swresample
    libboost_program_options-vc143-mt-x64-1_88
    libfftw3-3
    libfftw3f-3
    libfftw3l-3
  )

  target_link_libraries(flm PRIVATE
    tokenizers_cpp
    tokenizers_c
    sentencepiece
    ntdll wsock32 ws2_32 Bcrypt
    iphlpapi userenv psapi
  )

  add_custom_command(TARGET flm POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy $<TARGET_FILE:flm> ${CMAKE_SOURCE_DIR}/out/flm.exe
  )

  add_custom_target(check_dependencies ALL
    COMMAND ${CMAKE_COMMAND} -E echo "Checking for DLL dependencies..."
    COMMAND dumpbin /dependents $<TARGET_FILE:flm> | findstr /i ".dll"
    COMMENT "Checking for remaining DLL dependencies"
    DEPENDS flm
  )
else()
  # UNIX / Linux
  set(CMAKE_POSITION_INDEPENDENT_CODE ON)

  # XRT root (from AMD XDNA driver/XRT plugin)
  set(XRT_ROOT "/opt/xilinx/xrt" CACHE PATH "XRT installation root")
  set(XRT_INCLUDE_DIR "${XRT_ROOT}/include" CACHE PATH "XRT include directory")
  set(XRT_LIB_DIR     "${XRT_ROOT}/lib"     CACHE PATH "XRT lib directory")

  find_package(PkgConfig REQUIRED)
  pkg_check_modules(FFMPEG REQUIRED IMPORTED_TARGET libavformat libavcodec libavutil libswscale libswresample)
  pkg_check_modules(LIBDRM REQUIRED IMPORTED_TARGET libdrm)
  find_package(CURL REQUIRED)
  find_package(Threads REQUIRED)
  find_package(Boost 1.74 REQUIRED COMPONENTS program_options)

  target_include_directories(flm PUBLIC ${XRT_INCLUDE_DIR})
  target_link_directories(flm PUBLIC ${XRT_LIB_DIR})

  target_compile_definitions(flm PUBLIC DISABLE_ABI_CHECK=1 __LINUX__)

  target_link_libraries(flm PUBLIC
    xrt_coreutil
    PkgConfig::FFMPEG
    CURL::libcurl
    PkgConfig::LIBDRM
    Boost::program_options
    Threads::Threads
    dl
  )

  # Optional tokenizers/sentencepiece on Linux
  option(ENABLE_TOKENIZERS "Link tokenizers_cpp/tokenizers_c/sentencepiece if available" ON)
  if(ENABLE_TOKENIZERS)
    find_package(tokenizers_cpp CONFIG QUIET)
    if(tokenizers_cpp_FOUND)
      target_link_libraries(flm PRIVATE tokenizers_cpp)
    else()
      find_library(TOKENIZERS_CPP_LIB tokenizers_cpp)
      find_library(TOKENIZERS_C_LIB tokenizers_c)
      # Some distros export SentencePiece as sentencepiece or SentencePiece
      find_package(SentencePiece QUIET)
      if(SentencePiece_FOUND)
        set(SENTENCEPIECE_LIB SentencePiece::sentencepiece)
      else()
        find_library(SENTENCEPIECE_LIB sentencepiece)
      endif()
      if(TOKENIZERS_CPP_LIB AND TOKENIZERS_C_LIB AND SENTENCEPIECE_LIB)
        target_link_libraries(flm PRIVATE ${TOKENIZERS_CPP_LIB} ${TOKENIZERS_C_LIB} ${SENTENCEPIECE_LIB})
      else()
        message(WARNING "tokenizers_cpp/tokenizers_c/sentencepiece not found. Disable by -DENABLE_TOKENIZERS=OFF or run scripts/install_tokenizers_ubuntu_24_04.sh to install.")
      endif()
    endif()
  endif()

endif()