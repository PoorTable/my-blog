---
title: 'How to implement a horizontal snapping list in React Native? (part 2)'
description: 'Turn a snapping horizontal FlatList into a reusable slider component that tracks the active item with viewabilityConfigCallbackPairs, so the rest of the screen updates as you swipe.'
pubDate: 'Apr 28 2022'
series: 'Horizontal snapping list in React Native'
seriesPart: 2
tags: ['react-native']
heroImage: '../../assets/blog/snapping-list-part-2.jpg'
---

In my [previous article](/blog/how-i-tried-to-implement-horizontal-snapping-list-in-react-native/), I implemented a simple snapping horizontal FlatList or just a Slider.

This time I will show You how it can be used, and modified, I hope You will enjoy it! Let's get it started.

## What I’ll try to implement?

The idea is pretty simple — implement a slider, which won’t scroll the whole screen, but only the ‘sliding’ part, and it will affect the content of the screen.  
In my case — the sliding part will be an image, and the constant part — is more interesting, with the title of the image.

## Step 1 — Change the data structure

In the main file (In my case App.js) I will modify the structure of the data constant, now it contains the image URL, title, and id:

```jsx
const data = [
  {
    id: 1,
    title: 'Some important info 1',
    imageUrl: 'https://picsum.photos/1000',
  },
  {
    id: 2,
    title: 'Some important info 2',
    imageUrl: 'https://picsum.photos/1000',
  },
  {
    id: 3,
    title: 'Some important info 3',
    imageUrl: 'https://picsum.photos/1000',
  },
  {
    id: 4,
    title: 'Some important info 4',
    imageUrl: 'https://picsum.photos/1000',
  },
  {
    id: 5,
    title: 'Some important info 5',
    imageUrl: 'https://picsum.photos/1000',
  },
];
```

As long as the data is modified, the render item also should be changed, now code of the render item is following:

```jsx
const renderItem = ({ item }) => {
  return (
    <View style={styles.container}>
      <Image source={{ uri: item.imageUrl }} style={styles.image} />
      <Text style={styles.title}>{item.title}</Text>
    </View>
  );
};
```

(Styles I’ll provide a little bit later in this article)

## Step 2 — move Slider into a separate component

Let’s create a simple structure of files:

```
-src
--components
---horizontalSlider.js
```

The structure below is pretty simple and should be easy to understand.

horizontalSlider.js contains this pretty simple code:

```jsx
import React from 'react';
import { Dimensions, FlatList } from 'react-native';

export const HorizontalSlider = ({
  data,
  renderItem,
}) => {
  return (
    <FlatList
      data={data}
      renderItem={renderItem}
      horizontal
      snapToAlignment="center"
      decelerationRate="fast"
      snapToInterval={Dimensions.get('window').width}
      showsHorizontalScrollIndicator={false}
    />
  );
};
```

And this change is affecting the main file (App.js), now code in it is simplified and I have added the block with mocked text, but in the next changes I’ll make it show information about the sliding part:

```jsx
export const App = () => {
  return (
    <SafeAreaView>
      <View style={styles.bottomContainer}>
        <Text>Mocked temporary text</Text>
      </View>
      <HorizontalSlider
        data={data}
        renderItem={renderItem}
        onViewableItemChange={setViewableItem}
      />
    </SafeAreaView>
  );
};
```

## And the styles for the first two steps are:

```jsx
const styles = StyleSheet.create({
  container: {
    width: Dimensions.get('window').width,
    borderColor: '#27cc31',
    borderWidth: 2,
    alignItems: 'center',
    alignSelf: 'center',
  },
  title: {
    fontSize: 20,
  },
  image: {
    width: Dimensions.get('window').width - 20,
    height: Dimensions.get('window').width,
  },
  bottomContainer: {
    borderWidth: 1,
    alignItems: 'center',
  },
});
```

## Step 3 — Implement tracking of the active item:

Now we are diving deeper, and start work on the *most interesting* part of this article

**First of all**, I’ll modify the App function, and add the useState hook, which contains the current viewable item, and the default value is the first item in the data.

```jsx
const [viewableItem, setViewableItem] = useState(data[0]);
```

**The second part** — is an adjustment in the horizontalSlider file, I’ll implement  
viewabilityConfigCallbackPairs prop, this prop is waiting for the list of ViewabilityConfig/onViewableItemsChanged pairs.   
ViewabilityConfig — is an object which can have only 4 fields (minimumViewTime, viewAreaCoveragePercentThreshold, itemVisiblePercentThreshold, waitForInteraction) more info about this prop You can find in the [official RN documentation](https://reactnative.dev/docs/flatlist#viewabilityconfig).  
onViewableItemsChanged — it’s just a callback, the signature of this callback also can be easily found in the RN documentation

One mention, viewabilityConfigCallbackPairs — can’t be changed on the fly, it’ll crash an application, that’s why I’ll use useRef hook for it.

And the modified HorizontalSlider function is following:

```jsx
export const HorizontalSlider = ({
  data,
  renderItem,
  onViewableItemChange,
}) => {
  const onViewableItemsChanged = info => {
    if (info?.viewableItems[0]?.item && onViewableItemChange) {
      onViewableItemChange(info.viewableItems[0].item);
    }
  };

  const viewabilityConfig = {
    waitForInteraction: true,
    viewAreaCoveragePercentThreshold: 95,
  };

  const viewabilityConfigCallbackPairs = useRef([
    { onViewableItemsChanged, viewabilityConfig },
  ]);

  return (
    <FlatList
      data={data}
      renderItem={renderItem}
      horizontal
      snapToAlignment="center"
      decelerationRate="fast"
      snapToInterval={Dimensions.get('window').width}
      showsHorizontalScrollIndicator={false}
      viewabilityConfigCallbackPairs={viewabilityConfigCallbackPairs.current}
    />
  );
};
```

**Why** the info?.viewableItems[0]?.item validation is needed?   
The reason for this validation is hidden in the FlatList onViewableItemsChanged callback invocation process — it can be called when scrolling stopped on half of the items and the info.viewableItems is equal to null.

## Step 4 — See the result

![The finished slider: an image with its title above and below, changing as you swipe](../../assets/blog/how-to-implement-a-horizontal-snapping-list-in-react-native-part-2/finished-slider.gif)

## Conclusion

This is my second article, and I hope this article will be more helpful than the first one, and I hope someone will use it.  
Please, feel free to send feedback and share this article.

---

*Originally published on [Medium](https://medium.com/@poortable/reshow-to-implement-a-horizontal-snapping-list-in-react-native-part-2-5446ddfabd2c).*
