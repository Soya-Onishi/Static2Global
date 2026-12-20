// This static function `f` will be promoted into the global function.
static int f(void); 
static int k(void); 

int g(void) { 
    return f() + k(); 
}

static int f(void) { 
    return 1; 
}

static int k(void) { 
    return 3; 
}
