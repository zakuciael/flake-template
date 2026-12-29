/// Return the package name recorded by Cargo.
#[must_use]
pub const fn package_name() -> &'static str {
    env!("CARGO_PKG_NAME")
}

#[cfg(test)]
mod tests {
    #[test]
    fn has_a_name() {
        assert_ne!(super::package_name(), "");
    }
}
