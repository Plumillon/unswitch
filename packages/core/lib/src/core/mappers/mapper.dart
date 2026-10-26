abstract class Mapper<From, To>
    implements FromMapper<From, To>, ToMapper<From, To> {}

abstract class FromMapper<From, To> {
  To mapFrom(From from);
}

abstract class ToMapper<From, To> {
  From mapTo(To to);
}
