(function_definition
  "function" @open.function
  "endfunction" @close.function) @scope.function

(command
  name: (command_name) @mid.function.1
  (#any-of? @mid.function.1 return retur retu))

(if_statement
  "if" @open.if
  "endif" @close.if) @scope.if

(elseif_clause
  "elseif" @mid.if.1)

(else_clause
  "else" @mid.if.2)

(for_loop
  "for" @open.loop
  "endfor" @close.loop) @scope.loop

(while_loop
  "while" @open.loop
  "endwhile" @close.loop) @scope.loop

(command
  name: (command_name) @mid.loop.1
  (#any-of? @mid.loop.1 continue continu contin conti cont con))

(command
  name: (command_name) @mid.loop.2
  (#any-of? @mid.loop.2 break brea))
