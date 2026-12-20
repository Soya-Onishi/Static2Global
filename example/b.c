// This static function will be promoted into the global function.
static int h(void);

int m(void) { 
    return h(); 
}

static int h(void) { 
    return 2; 
}
