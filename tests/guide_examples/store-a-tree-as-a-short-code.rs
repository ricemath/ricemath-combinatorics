{
    use ricemath_combinatorics::{prufer_decode, prufer_encode};

    // A tree with 4 vertices: vertex 1 joins 0, 2 and 3. Each edge is a pair of vertices.
    let edges = [0, 1, 1, 2, 1, 3];
    let mut work = [0; 4];
    let mut code = [0; 2];
    prufer_encode(4, &edges, &mut work, &mut code).unwrap();
    println!("code {code:?}");

    // Read the edges back from the code.
    let mut back = [0; 6];
    prufer_decode(&code, &mut work, &mut back).unwrap();
    println!("edges {back:?}");
}
