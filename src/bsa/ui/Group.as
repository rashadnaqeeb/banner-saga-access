package bsa.ui
{
   /** A Tab stop: a named run of controls that Up/Down move through. */
   public class Group
   {
      /** Spoken when Tab enters the group; empty for none. */
      public var name:String;

      public var controls:Vector.<Control> = new Vector.<Control>();

      public function Group(name:String = "")
      {
         this.name = name;
      }

      public function add(c:Control):Control
      {
         if (c)
            controls.push(c);
         return c;
      }
   }
}
