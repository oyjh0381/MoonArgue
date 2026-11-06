///|
/// Fixed-universe packed set. Public operations return independent values.
pub struct ArgumentSet {
  priv capacity : Int32
  priv words : Array[UInt32]
}

///|
pub fn ArgumentSet::empty(capacity : Int32) -> ArgumentSet raise ArgueError {
  if capacity < 0 || capacity > 100000 {
    raise ArgueError("E_SIZE: invalid set universe")
  }
  { capacity, words: Array::make((capacity + 31) / 32, 0U), }
}

///|
pub fn ArgumentSet::from_nodes(
  capacity : Int32,
  nodes : Array[Int32],
) -> ArgumentSet raise ArgueError {
  let result = ArgumentSet::empty(capacity)
  for node in nodes {
    if node < 0 || node >= capacity {
      raise ArgueError("E_NODE: set member outside universe")
    }
    if result.member_unchecked(node) {
      raise ArgueError("E_DUPLICATE: repeated set member")
    }
    result.insert_unchecked(node)
  }
  result
}

///|
fn ArgumentSet::member_unchecked(self : ArgumentSet, node : Int32) -> Bool {
  (self.words[node / 32] & (1U << (node % 32))) != 0U
}

///|
fn ArgumentSet::insert_unchecked(self : ArgumentSet, node : Int32) -> Unit {
  self.words[node / 32] = self.words[node / 32] | (1U << (node % 32))
}

///|
fn ArgumentSet::erase_unchecked(self : ArgumentSet, node : Int32) -> Unit {
  self.words[node / 32] = self.words[node / 32] & (1U << (node % 32)).lnot()
}

///|
pub fn ArgumentSet::universe(self : ArgumentSet) -> Int32 {
  self.capacity
}

///|
pub fn ArgumentSet::contains(
  self : ArgumentSet,
  node : Int32,
) -> Bool raise ArgueError {
  if node < 0 || node >= self.capacity {
    raise ArgueError("E_NODE: set membership outside universe")
  }
  self.member_unchecked(node)
}

///|
pub fn ArgumentSet::nodes(self : ArgumentSet) -> Array[Int32] {
  let result = []
  for i = 0; i < self.capacity; i = i + 1 {
    if self.member_unchecked(i) {
      result.push(i)
    }
  }
  result
}

///|
pub fn ArgumentSet::cardinality(self : ArgumentSet) -> Int32 {
  let mut count = 0
  for word in self.words {
    let mut bits = word
    while bits != 0U {
      bits = bits & (bits - 1U)
      count = count + 1
    }
  }
  count
}

///|
pub fn ArgumentSet::is_empty(self : ArgumentSet) -> Bool {
  self.words.all(w => w == 0U)
}

///|
fn ArgumentSet::require_same(
  self : ArgumentSet,
  other : ArgumentSet,
) -> Unit raise ArgueError {
  if self.capacity != other.capacity {
    raise ArgueError("E_SIZE: set universes differ")
  }
}

///|
pub fn ArgumentSet::union(
  self : ArgumentSet,
  other : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  self.require_same(other)
  {
    capacity: self.capacity,
    words: Array::makei(self.words.length(), i => self.words[i] | other.words[i]),
  }
}

///|
pub fn ArgumentSet::intersection(
  self : ArgumentSet,
  other : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  self.require_same(other)
  {
    capacity: self.capacity,
    words: Array::makei(self.words.length(), i => self.words[i] & other.words[i]),
  }
}

///|
pub fn ArgumentSet::difference(
  self : ArgumentSet,
  other : ArgumentSet,
) -> ArgumentSet raise ArgueError {
  self.require_same(other)
  {
    capacity: self.capacity,
    words: Array::makei(self.words.length(), i => {
      self.words[i] & other.words[i].lnot()
    }),
  }
}

///|
pub fn ArgumentSet::subset_of(
  self : ArgumentSet,
  other : ArgumentSet,
) -> Bool raise ArgueError {
  self.require_same(other)
  for i = 0; i < self.words.length(); i = i + 1 {
    if (self.words[i] & other.words[i].lnot()) != 0U {
      return false
    }
  }
  true
}

///|
pub fn ArgumentSet::same_members(
  self : ArgumentSet,
  other : ArgumentSet,
) -> Bool {
  self.capacity == other.capacity && self.words == other.words
}

///|
pub fn ArgumentSet::complement(self : ArgumentSet) -> ArgumentSet {
  let result = { capacity: self.capacity, words: self.words.copy(), }
  for i = 0; i < result.capacity; i = i + 1 {
    if result.member_unchecked(i) {
      result.erase_unchecked(i)
    } else {
      result.insert_unchecked(i)
    }
  }
  result
}

///|
pub fn ArgumentSet::with_member(
  self : ArgumentSet,
  node : Int32,
) -> ArgumentSet raise ArgueError {
  ignore(self.contains(node))
  let result = { capacity: self.capacity, words: self.words.copy(), }
  result.insert_unchecked(node)
  result
}

///|
pub fn ArgumentSet::without_member(
  self : ArgumentSet,
  node : Int32,
) -> ArgumentSet raise ArgueError {
  ignore(self.contains(node))
  let result = { capacity: self.capacity, words: self.words.copy(), }
  result.erase_unchecked(node)
  result
}
