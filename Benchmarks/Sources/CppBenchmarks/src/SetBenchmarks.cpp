//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift Collections open source project
//
// Copyright (c) 2021 - 2026 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
//
// SPDX-License-Identifier: Apache-2.0 WITH Swift-exception
//
//===----------------------------------------------------------------------===//

// modified by narumij

#include <set>
#include <cstdlib>
#include <functional>
#include <algorithm>
#include "SetBenchmarks.h"
#include "Utils.h"

void *
cpp_set_create(const intptr_t *start, size_t count)
{
  auto set = new std::set<intptr_t>(start, start + count);
  return set;
}

void
cpp_set_destroy(void *ptr)
{
  delete static_cast<std::set<intptr_t> *>(ptr);
}

void
cpp_set_from_int_range(intptr_t count)
{
  auto set = std::set<intptr_t>();
  for (intptr_t i = 0; i < count; i++) {
    set.insert(identity(i));
  }
  black_hole(&set);
}

void
cpp_set_from_int_buffer(const intptr_t *start, size_t count)
{
  auto set = std::set<intptr_t>(start, start + count);
  black_hole(&set);
}

void
cpp_set_insert_integers(const intptr_t *start, size_t count, bool reserve)
{
  auto set = std::set<intptr_t>();
//  if (reserve) set.reserve(count);
  auto end = start + count;
  for (auto p = start; p != end; ++p) {
    set.insert(*identity(p));
  }
  black_hole(&set);
}

void
cpp_set_iterate(void *ptr)
{
  auto set = static_cast<std::set<intptr_t> *>(ptr);
  for (auto it = set->cbegin(); it != set->cend(); ++it) {
    black_hole(*it);
  }
}

void
cpp_set_lookups(void *ptr, const intptr_t *start, size_t count, bool expectMatch)
{
  auto set = static_cast<std::set<intptr_t> *>(ptr);
  for (auto it = start; it < start + count; ++it) {
    auto found = set->find(*it) != set->end();
    if (found != expectMatch) { abort(); }
  }
}

void
cpp_set_lookups_2(void *ptr, const intptr_t *start, size_t count, bool expectMatch)
{
  auto set = static_cast<std::set<intptr_t> *>(ptr);
  for (auto it = start; it < start + count; ++it) {
    auto it2 = set->find(*it);
    auto found = it2 != set->end();
    if (expectMatch && *it2 != *it) { abort(); }
  }
}

void
cpp_set_removals(void *ptr, const intptr_t *start, size_t count)
{
  auto set = static_cast<std::set<intptr_t> *>(ptr);
  for (auto it = start; it < start + count; ++it) {
    identity(set)->erase(*it);
  }
}

void
cpp_set_count(void *ptr, const intptr_t *start, size_t count, bool expectMatch) {
  auto map = static_cast<std::set<intptr_t> *>(ptr);
  for (auto it = start; it < start + count; ++it) {
    size_t count = map->count(*it);
    if ((expectMatch ? 1 : 0) != count) {
      abort();
    }
  }
}

#ifdef BENCHMARK_ABSL_BTREE
#include <absl/container/btree_set.h>

void *
cpp_btree_set_create(const intptr_t *start, size_t count)
{
  return new absl::btree_set<intptr_t>(start, start + count);
}

void
cpp_btree_set_destroy(void *ptr)
{
  auto set = static_cast<absl::btree_set<intptr_t> *>(ptr);
  delete set;
}

void
cpp_btree_set_lookups(void *ptr, const intptr_t *start, size_t count, bool expectMatch)
{
  auto set = static_cast<absl::btree_set<intptr_t> *>(ptr);
  for (auto it = start; it < start + count; ++it) {
    auto found = set->find(*it) != set->end();
    if (found != expectMatch) { abort(); }
  }
}

void
cpp_btree_set_removals(void *ptr, const intptr_t *start, size_t count)
{
  auto set = static_cast<absl::btree_set<intptr_t> *>(ptr);
  for (auto it = start; it < start + count; ++it) {
    identity(set)->erase(*it);
  }
}

void
cpp_btree_set_insert_integers(const intptr_t *start, size_t count)
{
  auto set = absl::btree_set<intptr_t>();
  auto end = start + count;
  for (auto p = start; p != end; ++p) {
    set.insert(*identity(p));
  }
  black_hole(&set);
}
#endif
