#include <stdio.h>

int f(void);
int h(void);

int main(void) { 
    printf("%d\n", f() + h());
    return 0;
}
