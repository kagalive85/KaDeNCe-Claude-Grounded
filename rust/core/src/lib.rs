pub mod noise;
pub mod world;
pub fn parse_layout(s: &str) -> world::Layout { serde_json::from_str(s).expect("layout.json") }
pub mod sim;
pub mod mesh;
