
template <class Item> Item* T_Factory<Item>::instance_=0 ;

template <class Item>
void T_Factory<Item>::Install(Item *instance) {
	// Delete old instance if it exists to prevent memory leak
	if (instance_ != 0 && instance_ != instance) {
		delete instance_ ;
	}
	instance_=instance ;
}
template <class Item>
Item* T_Factory<Item>::GetInstance() {
	return instance_ ;
}
